import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../app/theme.dart';
import 'Shared_UI_widgets.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/dashboard/market_data.dart';
import '../screens/dashboard/market_screen.dart';
import '../screens/holdings/holdings_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/watchlist/watchlists_screen.dart';

enum _DeskTab { dashboard, watchlists, holdings, orders }

class DeskNavigation extends ConsumerStatefulWidget {
  const DeskNavigation({super.key});

  @override
  ConsumerState<DeskNavigation> createState() => _DeskNavigationState();
}

class _DeskNavigationState extends ConsumerState<DeskNavigation> {
  final _scrollPositions = PageStorageBucket();
  var _tab = _DeskTab.dashboard;
  int? _watchlistId;

  void _selectTab(_DeskTab tab) => setState(() => _tab = tab);

  void _browseMarket({bool search = false}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('021Trade')),
          body: SafeArea(
            top: false,
            child: ContentWidth(child: MarketScreen(startWithSearch: search)),
          ),
        ),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(),
          body: const SafeArea(
            top: false,
            child: ContentWidth(child: ProfileScreen()),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the feed running even when no quotes are on screen.
    ref.watch(marketProvider.select((_) => true));
    final screen = switch (_tab) {
      _DeskTab.dashboard => DashboardScreen(
        onBrowseMarket: _browseMarket,
        onFindStocks: () => _browseMarket(search: true),
        onOpenProfile: _openProfile,
        onWatchlists: () => _selectTab(_DeskTab.watchlists),
        onHoldings: () => _selectTab(_DeskTab.holdings),
        onOrders: () => _selectTab(_DeskTab.orders),
      ),
      _DeskTab.watchlists => WatchlistsScreen(
        selectedId: _watchlistId,
        onSelect: (id) => setState(() => _watchlistId = id),
      ),
      _DeskTab.holdings => HoldingsScreen(onBrowseMarket: _browseMarket),
      _DeskTab.orders => const OrdersScreen(),
    };
    final colors = context.deskColors;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ContentWidth(
            child: PageStorage(bucket: _scrollPositions, child: screen),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(top: BorderSide(color: colors.outline)),
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentWidth),
              child: NavigationBar(
                selectedIndex: _tab.index,
                onDestinationSelected: (index) =>
                    _selectTab(_DeskTab.values[index]),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Dashboard',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.list_alt_outlined),
                    selectedIcon: Icon(Icons.format_list_bulleted_rounded),
                    label: 'Watchlists',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.work_outline_rounded),
                    selectedIcon: Icon(Icons.work_rounded),
                    label: 'Holdings',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.schedule_outlined),
                    selectedIcon: Icon(Icons.watch_later_rounded),
                    label: 'Orders',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
