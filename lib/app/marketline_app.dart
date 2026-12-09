import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/desk_widgets.dart';
import '../features/holdings/presentation/holdings_screen.dart';
import '../features/market/application/market_providers.dart';
import '../features/market/presentation/market_screen.dart';
import '../features/trading/presentation/orders_screen.dart';
import '../features/watchlists/presentation/watchlists_screen.dart';
import 'theme.dart';

class MarketlineApp extends StatelessWidget {
  const MarketlineApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Marketline',
    theme: buildDeskTheme(),
    debugShowCheckedModeBanner: false,
    home: const _TradingDesk(),
  );
}

class _TradingDesk extends ConsumerStatefulWidget {
  const _TradingDesk();

  @override
  ConsumerState<_TradingDesk> createState() => _TradingDeskState();
}

class _TradingDeskState extends ConsumerState<_TradingDesk> {
  final _scrollPositions = PageStorageBucket();
  var _tab = 0;
  int? _watchlistId;

  @override
  Widget build(BuildContext context) {
    // Start the feed at the desk level even when no quotes are on screen.
    ref.watch(marketProvider.select((_) => true));
    final screen = switch (_tab) {
      0 => const MarketScreen(),
      1 => WatchlistsScreen(
        selectedId: _watchlistId,
        onSelect: (id) => setState(() => _watchlistId = id),
      ),
      2 => HoldingsScreen(onBrowseMarket: () => setState(() => _tab = 0)),
      _ => const OrdersScreen(),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: Column(
              children: [
                const _DeskHeader(),
                Expanded(
                  child: PageStorage(bucket: _scrollPositions, child: screen),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (tab) => setState(() => _tab = tab),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.candlestick_chart_outlined),
              selectedIcon: Icon(Icons.candlestick_chart_rounded),
              label: 'Market',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmarks_outlined),
              selectedIcon: Icon(Icons.bookmarks_rounded),
              label: 'Watchlists',
            ),
            NavigationDestination(
              icon: Icon(Icons.donut_large_outlined),
              selectedIcon: Icon(Icons.donut_large_rounded),
              label: 'Holdings',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Orders',
            ),
          ],
        ),
      ),
    );
  }
}

class _DeskHeader extends StatelessWidget {
  const _DeskHeader();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: DeskColors.gain,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.show_chart_rounded,
                color: DeskColors.background,
                size: 24,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Marketline',
                style: Theme.of(context).textTheme.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: DeskColors.outline),
                borderRadius: BorderRadius.circular(20),
                color: DeskColors.surface,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Text(
                  'PAPER TRADING',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          ],
        ),
      ),
      const Divider(),
    ],
  );
}
