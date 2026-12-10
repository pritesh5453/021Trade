import 'dart:async';

import 'package:assignment/core/app_preference.dart';
import 'package:assignment/core/money.dart';
import 'package:assignment/main.dart' show MarketlineApp;
import 'package:assignment/screens/dashboard/market_data.dart';
import 'package:assignment/screens/dashboard/market_screen.dart';
import 'package:assignment/screens/holdings/holdings_providers.dart';
import 'package:assignment/screens/orders/trading_account.dart';
import 'package:assignment/screens/profile/app_preferences.dart';
import 'package:assignment/screens/watchlist/watchlists_controller.dart';
import 'package:assignment/utils/stock_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

void main() {
  testWidgets('startup displays the supplied logo until account restore', (
    tester,
  ) async {
    final store = _StartupStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [localStoreProvider.overrideWithValue(store)],
        child: const MarketlineApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    final logo = tester.widget<Image>(find.byType(Image));
    final asset = (logo.image as ResizeImage).imageProvider as AssetImage;
    expect(asset.assetName, 'assets/images/app_logo.png');
    expect(find.text('Loading workspace'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    store.ready.complete();
    await _finishStartup(tester);
    expect(find.text('Loading workspace'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the profile switches palettes and restores the saved choice', (
    tester,
  ) async {
    final store = MemoryStore();
    await _openDesk(tester, store: store);
    ThemeData theme() => Theme.of(tester.element(find.byType(Scaffold).last));
    Future<void> chooseTheme(String label) async {
      final option = find.text(label);
      await tester.scrollUntilVisible(option, 150);
      await tester.pump();
      await tester.tap(option);
      await _transition(tester);
    }

    expect(theme().scaffoldBackgroundColor, const Color(0xFF0C111B));
    await tester.tap(find.byTooltip('Profile'));
    await _transition(tester);
    await chooseTheme('Light');
    expect(theme().brightness, Brightness.light);
    expect(theme().scaffoldBackgroundColor, const Color(0xFFF8FAFC));
    expect(theme().colorScheme.surface, Colors.white);
    expect(theme().colorScheme.primary, const Color(0xFF16A34A));
    expect(theme().colorScheme.error, const Color(0xFFDC2626));
    expect(theme().colorScheme.onSurfaceVariant, const Color(0xFF64748B));
    expect(await store.read(AppPreferencesController.storageKey), {
      'theme': 'light',
      'hideBalance': false,
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await _openDesk(tester, store: store);
    expect(theme().brightness, Brightness.light);
    await tester.tap(find.byTooltip('Profile'));
    await _transition(tester);
    await chooseTheme('Dark');
    expect(theme().brightness, Brightness.dark);
    expect(await store.read(AppPreferencesController.storageKey), {
      'theme': 'dark',
      'hideBalance': false,
    });

    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    dispatcher.platformBrightnessTestValue = Brightness.light;
    await chooseTheme('System default');
    expect(theme().brightness, Brightness.light);
    expect(await store.read(AppPreferencesController.storageKey), {
      'theme': 'system',
      'hideBalance': false,
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await _openDesk(tester, store: store);
    expect(theme().brightness, Brightness.light);
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    await _transition(tester);
    expect(theme().brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('profile balance preference covers wallet and buy ticket', (
    tester,
  ) async {
    final store = MemoryStore();
    await store.write(AppPreferencesController.storageKey, {'theme': 'light'});
    final container = await _openDesk(tester, store: store);
    final cash = container.read(tradingProvider).requireValue.cash;
    final balance = find.text(formatPaise(cash));
    final hidden = find.text('Hidden');
    final hide = find.byTooltip('Hide balance across the app');
    final show = find.byTooltip('Show balance across the app');

    await tester.tap(find.byTooltip('Profile'));
    await _transition(tester);
    expect(balance, findsOneWidget);
    await tester.tap(hide);
    await _transition(tester);
    expect(hidden, findsOneWidget);
    expect(balance, findsNothing);
    expect(await store.read(AppPreferencesController.storageKey), {
      'theme': 'light',
      'hideBalance': true,
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await _openDesk(tester, store: store);
    final wallet = find.text('Wallet');
    await tester.scrollUntilVisible(wallet, 150);
    await tester.tap(wallet);
    await _transition(tester);
    expect(hidden, findsOneWidget);
    expect(balance, findsNothing);
    await tester.tapAt(const Offset(10, 70));
    await _transition(tester);

    await _goTo(tester, 1);
    await tester.tap(find.text('RELIANCE'));
    await _transition(tester);
    expect(hidden, findsOneWidget);
    expect(balance, findsNothing);
    await tester.enterText(find.byType(TextField), '1000000');
    await tester.tap(find.text('Place Buy order'));
    await _transition(tester);
    expect(find.text('Insufficient funds.'), findsOneWidget);
    expect(find.textContaining(formatPaise(cash)), findsNothing);

    await tester.pageBack();
    await _transition(tester);
    await _goTo(tester, 0);
    await tester.tap(find.byTooltip('Profile'));
    await _transition(tester);
    await tester.tap(show);
    await _transition(tester);
    expect(balance, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('market search and direction filters preserve quote navigation', (
    tester,
  ) async {
    await _openDesk(tester);
    final viewAll = find.widgetWithText(TextButton, 'View all');
    await tester.scrollUntilVisible(viewAll, 160);
    await tester.pump();
    await tester.tap(viewAll);
    await _transition(tester);
    await tester.tap(find.text('Losers'));
    await _transition(tester);
    expect(
      tester
          .widgetList<QuoteRow>(find.byType(QuoteRow))
          .map((row) => row.stock),
      contains(Stock.infy),
    );
    expect(
      tester
          .widgetList<QuoteRow>(find.byType(QuoteRow))
          .map((row) => row.stock),
      isNot(contains(Stock.reliance)),
    );

    await tester.tap(find.byTooltip('Search stocks'));
    await _transition(tester);
    await tester.enterText(find.byType(TextField), 'Airtel');
    await _transition(tester);
    expect(
      tester.widget<QuoteRow>(find.byType(QuoteRow)).stock,
      Stock.bhartiAirtel,
    );
    await tester.tap(find.byType(QuoteRow));
    await _transition(tester);
    expect(find.text('Price chart'), findsOneWidget);
    expect(find.text('BHARTIARTL'), findsOneWidget);
    await tester.tap(find.text('1D'));
    await _transition(tester);
    await tester.tapAt(tester.getCenter(find.byType(StockPriceChart)));
    await tester.pump();
    expect(find.byTooltip('Clear chart selection'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sell'));
    await _transition(tester);
    expect(find.text('Place Sell order'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('market and ten holdings stay usable while stress ticks arrive', (
    tester,
  ) async {
    final store = MemoryStore();
    await store.write(
      TradingController.storageKey,
      TradingAccount(
        cash: 0,
        positions: {
          for (final stock in Stock.values)
            stock: Position(quantity: 1, cost: stock.openingPrice),
        },
        orders: [],
      ).toJson(),
    );
    final container = await _openDesk(tester, store: store);
    expect(container.read(tickRateProvider), TickRate.fast);

    final viewAll = find.widgetWithText(TextButton, 'View all');
    await tester.scrollUntilVisible(viewAll, 160);
    await tester.tap(viewAll);
    await _transition(tester);
    final market = find.byKey(const PageStorageKey('market'));
    final verticalScroll = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    final lastQuote = find.byWidgetPredicate(
      (widget) => widget is QuoteRow && widget.stock == Stock.axisBank,
    );
    final marketScroller = find.descendant(
      of: market,
      matching: verticalScroll,
    );
    await tester.scrollUntilVisible(
      lastQuote,
      140,
      scrollable: marketScroller,
      duration: const Duration(milliseconds: 200),
    );
    await tester.pump();
    expect(lastQuote, findsOneWidget);
    expect(
      tester.state<ScrollableState>(marketScroller).position.pixels,
      greaterThan(0),
    );
    Navigator.of(tester.element(market)).pop();
    await _transition(tester);

    await _goTo(tester, 2);
    final holdings = find.byKey(const PageStorageKey('holdings'));
    final holdingsScroller = find.descendant(
      of: holdings,
      matching: verticalScroll,
    );
    final before = container.read(marketProvider)[Stock.reliance]!.revision;
    for (var tick = 0; tick < 5; tick++) {
      await tester.drag(holdingsScroller, const Offset(0, -120));
      await tester.pump(const Duration(milliseconds: 200));
    }
    final scrollable = tester.state<ScrollableState>(holdingsScroller);
    expect(scrollable.position.pixels, greaterThan(0));
    expect(
      container.read(marketProvider)[Stock.reliance]!.revision,
      before + 5,
    );
    expect(
      container.read(tradingProvider).requireValue.positions,
      hasLength(10),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('create a list, buy from a quote, sell from holdings', (
    tester,
  ) async {
    final container = await _openDesk(tester);
    await _goTo(tester, 1);
    await tester.tap(find.byTooltip('New watchlist'));
    await _transition(tester);
    await tester.enterText(find.byType(TextField), 'Interview');
    await tester.tap(find.text('Save'));
    await _transition(tester);
    expect(find.text('This watchlist is empty'), findsOneWidget);
    await tester.tap(find.text('Add stocks'));
    await _transition(tester);
    await tester.enterText(find.byType(TextField), 'Reliance');
    await _transition(tester);
    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Axis');
    await _transition(tester);
    expect(find.text('AXISBANK'), findsOneWidget);
    await tester.tap(find.text('Add selected (1)'));
    await _transition(tester);

    await tester.tap(find.text('RELIANCE'));
    await _transition(tester);
    expect(find.text('Order ticket'), findsOneWidget);
    expect(find.text('LIVE LTP'), findsOneWidget);
    final quantity = find.byType(TextField);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();
    expect(tester.widget<TextField>(quantity).controller!.text, '2');
    final buyButton = find.text('Place Buy order');
    await tester.enterText(quantity, '1.5');
    await tester.tap(buyButton);
    await _transition(tester);
    expect(find.textContaining('Enter a whole quantity'), findsOneWidget);
    await tester.enterText(quantity, '1000000');
    await tester.tap(buyButton);
    await _transition(tester);
    expect(find.textContaining('Insufficient funds'), findsOneWidget);

    await tester.enterText(quantity, '2');
    await tester.pump();
    final live = container.read(marketProvider)[Stock.reliance]!.price;
    expect(find.text(formatPaise(live * 2)), findsOneWidget);
    await tester.tap(buyButton);
    await _transition(tester);
    expect(find.text('Order filled'), findsOneWidget);
    expect(find.text('Buy · RELIANCE · Market'), findsOneWidget);
    final bought = container.read(tradingProvider).requireValue.orders.single;
    expect(bought.price, live);
    await tester.tap(find.text('Done'));
    await _transition(tester);

    await _goTo(tester, 0);
    final wallet = find.text('Wallet');
    await tester.scrollUntilVisible(wallet, 120);
    await tester.pump();
    await tester.tap(wallet);
    await _transition(tester);
    expect(find.text('Available cash'), findsOneWidget);
    expect(
      find.text(formatPaise(container.read(tradingProvider).requireValue.cash)),
      findsOneWidget,
    );
    expect(find.text(formatPaise(bought.value)), findsWidgets);
    await tester.tapAt(const Offset(10, 70));
    await _transition(tester);

    await _goTo(tester, 2);
    expect(find.text('2 shares'), findsOneWidget);
    expect(find.text('TOTAL P&L'), findsOneWidget);
    await tester.tap(find.text('Positions'));
    await _transition(tester);
    expect(find.textContaining('Cost ₹'), findsOneWidget);
    await tester.tap(find.byTooltip('Sort holdings'));
    await _transition(tester);
    await tester.tap(
      find.widgetWithText(PopupMenuItem<HoldingsSort>, 'Symbol (A–Z)'),
    );
    await _transition(tester);
    expect(find.text('Sort: Symbol'), findsOneWidget);
    await tester.tap(find.text('RELIANCE'));
    await _transition(tester);
    await tester.tap(find.text('Sell'));
    await tester.enterText(quantity, '3');
    await tester.tap(find.text('Place Sell order'));
    await _transition(tester);
    expect(find.text('You can sell up to 2 shares.'), findsOneWidget);
    await tester.enterText(quantity, '2');
    await tester.tap(find.text('Place Sell order'));
    await _transition(tester);
    expect(find.text('Sell · RELIANCE · Market'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await _transition(tester);
    expect(find.text('No open positions'), findsOneWidget);

    await _goTo(tester, 3);
    await tester.tap(find.text('Pending'));
    await _transition(tester);
    expect(find.text('No pending orders'), findsOneWidget);
    await tester.tap(find.text('Executed'));
    await _transition(tester);
    expect(find.text('EXECUTED'), findsNWidgets(2));
    expect(find.textContaining('Sell · 2 shares'), findsOneWidget);
    expect(find.textContaining('Buy · 2 shares'), findsOneWidget);

    await tester.tap(find.byTooltip('Search orders'));
    await _transition(tester);
    await tester.enterText(find.byType(TextField), 'buy reliance');
    await _transition(tester);
    expect(find.textContaining('Buy · 2 shares'), findsOneWidget);
    expect(find.textContaining('Sell · 2 shares'), findsNothing);

    await tester.enterText(find.byType(TextField), '#${bought.id}');
    await _transition(tester);
    expect(find.text('EXECUTED'), findsOneWidget);
    await tester.tap(find.text('RELIANCE'));
    await _transition(tester);
    expect(find.text('Order receipt'), findsOneWidget);
    expect(find.text('#${bought.id}'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('drag swaps keyed rows and removal edits the same watchlist', (
    tester,
  ) async {
    final container = await _openDesk(tester);
    await _goTo(tester, 1);
    await tester.tap(find.byTooltip('Search watchlist'));
    await _transition(tester);
    await tester.enterText(find.byType(TextField), 'Axis');
    await _transition(tester);
    expect(
      tester.widget<QuoteRow>(find.byType(QuoteRow)).stock,
      Stock.axisBank,
    );
    expect(find.byTooltip('Drag to reorder AXISBANK'), findsNothing);
    await tester.tap(find.byTooltip('Close search'));
    await _transition(tester);
    final handle = find.byTooltip('Drag to reorder RELIANCE');
    await tester.drag(handle, const Offset(0, 105));
    await _transition(tester);
    final reordered = container.read(watchlistsProvider).requireValue.first;
    expect(reordered.stocks.first, Stock.hdfcBank);
    expect(reordered.stocks, contains(Stock.reliance));

    await tester.tap(find.byTooltip('Manage watchlist'));
    await _transition(tester);
    await tester.tap(find.text('Remove stocks'));
    await _transition(tester);
    await tester.tap(find.byTooltip('Remove SBIN'));
    await _transition(tester);
    expect(find.text('SBIN'), findsNothing);
    final edited = container.read(watchlistsProvider).requireValue.first;
    expect(edited.stocks, isNot(contains(Stock.sbin)));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _StartupStore extends MemoryStore {
  final ready = Completer<void>();

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    if (key == TradingController.storageKey) await ready.future;
    return super.read(key);
  }
}

Future<ProviderContainer> _openDesk(
  WidgetTester tester, {
  MemoryStore? store,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [localStoreProvider.overrideWithValue(store ?? MemoryStore())],
      child: const MarketlineApp(),
    ),
  );
  await _finishStartup(tester);
  return ProviderScope.containerOf(tester.element(find.byType(MarketlineApp)));
}

Future<void> _finishStartup(WidgetTester tester) async {
  final navigation = find.byType(NavigationBar);
  const step = Duration(milliseconds: 250);
  for (
    var attempt = 0;
    attempt < 20 && navigation.evaluate().isEmpty;
    attempt++
  ) {
    await tester.pump(step);
  }
  expect(navigation, findsOneWidget);
  await tester.pump(step);
}

Future<void> _goTo(WidgetTester tester, int index) async {
  await tester.tap(find.byType(NavigationDestination).at(index));
  await _transition(tester);
}

// Live tick animations are intentionally continuous.
Future<void> _transition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 650));
  await tester.pump(const Duration(milliseconds: 650));
  await tester.pump();
}
