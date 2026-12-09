import 'package:assignment/app/marketline_app.dart';
import 'package:assignment/core/local_store.dart';
import 'package:assignment/core/money.dart';
import 'package:assignment/features/holdings/application/holdings_providers.dart';
import 'package:assignment/features/market/application/market_providers.dart';
import 'package:assignment/features/market/domain/stock.dart';
import 'package:assignment/features/market/presentation/quote_row.dart';
import 'package:assignment/features/market/presentation/stock_price_chart.dart';
import 'package:assignment/features/profile/application/appearance_controller.dart';
import 'package:assignment/features/trading/application/trading_controller.dart';
import 'package:assignment/features/watchlists/application/watchlists_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

void main() {
  testWidgets('the profile switches palettes and restores the saved choice', (
    tester,
  ) async {
    final store = MemoryStore();
    await _openDesk(tester, store: store);
    ThemeData theme() => Theme.of(tester.element(find.byType(Scaffold).last));

    expect(theme().scaffoldBackgroundColor, const Color(0xFF0C111B));
    await tester.tap(find.byTooltip('Profile'));
    await _transition(tester);
    await tester.tap(find.text('Light'));
    await _transition(tester);
    expect(theme().brightness, Brightness.light);
    expect(theme().scaffoldBackgroundColor, const Color(0xFFF8FAFC));
    expect(theme().colorScheme.surface, Colors.white);
    expect(theme().colorScheme.primary, const Color(0xFF16A34A));
    expect(theme().colorScheme.error, const Color(0xFFDC2626));
    expect(theme().colorScheme.onSurfaceVariant, const Color(0xFF64748B));
    expect(await store.read(AppearanceController.storageKey), {
      'theme': 'light',
    });

    await tester.pumpWidget(const SizedBox.shrink());
    await _openDesk(tester, store: store);
    expect(theme().brightness, Brightness.light);
    await tester.tap(find.byTooltip('Profile'));
    await _transition(tester);
    await tester.tap(find.text('Dark'));
    await _transition(tester);
    expect(theme().brightness, Brightness.dark);
    expect(await store.read(AppearanceController.storageKey), {
      'theme': 'dark',
    });
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('market search and direction filters preserve quote navigation', (
    tester,
  ) async {
    await _openDesk(tester);
    expect(find.text('Market overview'), findsOneWidget);
    final viewAll = find.widgetWithText(TextButton, 'All stocks');
    await tester.ensureVisible(viewAll);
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
    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.tap(find.text('Add selected (1)'));
    await _transition(tester);

    await tester.tap(find.text('RELIANCE'));
    await _transition(tester);
    expect(find.text('Order ticket'), findsOneWidget);
    expect(find.text('LIVE LTP'), findsOneWidget);
    final quantity = find.byType(TextField);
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
    await tester.tap(find.text('Wallet'));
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
      find.widgetWithText(CheckedPopupMenuItem<HoldingsSort>, 'Symbol (A–Z)'),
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
  await _transition(tester);
  return ProviderScope.containerOf(tester.element(find.byType(MarketlineApp)));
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
