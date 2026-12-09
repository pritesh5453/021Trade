import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/desk_widgets.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/holdings/presentation/holdings_screen.dart';
import '../features/market/application/market_providers.dart';
import '../features/market/presentation/market_screen.dart';
import '../features/profile/application/appearance_controller.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/trading/presentation/orders_screen.dart';
import '../features/watchlists/presentation/watchlists_screen.dart';
import 'theme.dart';

class MarketlineApp extends ConsumerWidget {
  const MarketlineApp({super.key});

  static final _lightTheme = buildDeskTheme(Brightness.light);
  static final _darkTheme = buildDeskTheme(Brightness.dark);

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    title: 'Marketline',
    theme: _lightTheme,
    darkTheme: _darkTheme,
    themeMode: ref.watch(
      appearanceProvider.select((state) => state.value ?? ThemeMode.dark),
    ),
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

  void _browseMarket() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Marketline')),
          body: const SafeArea(
            top: false,
            child: ContentWidth(child: MarketScreen()),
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
    // Start the feed at the desk level even when no quotes are on screen.
    ref.watch(marketProvider.select((_) => true));
    final screen = switch (_tab) {
      0 => DashboardScreen(onBrowseMarket: _browseMarket),
      1 => WatchlistsScreen(
        selectedId: _watchlistId,
        onSelect: (id) => setState(() => _watchlistId = id),
      ),
      2 => HoldingsScreen(onBrowseMarket: _browseMarket),
      _ => const OrdersScreen(),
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
            child: Column(
              children: [
                if (_tab != 1) _DeskHeader(onProfile: _openProfile),
                Expanded(
                  child: PageStorage(bucket: _scrollPositions, child: screen),
                ),
              ],
            ),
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
                selectedIndex: _tab,
                onDestinationSelected: (tab) => setState(() => _tab = tab),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: 'Dashboard',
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
          ),
        ),
      ),
    );
  }
}

class _DeskHeader extends StatelessWidget {
  const _DeskHeader({required this.onProfile});

  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.gain,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.show_chart_rounded,
                  color: colors.onGain,
                  size: 24,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Marketline',
                      style: Theme.of(context).textTheme.titleLarge,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Paper trading',
                      style: TextStyle(color: colors.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Profile',
                onPressed: onProfile,
                style: IconButton.styleFrom(
                  backgroundColor: colors.blue.withValues(alpha: .12),
                  foregroundColor: colors.blue,
                ),
                icon: const ExcludeSemantics(
                  child: Text(
                    'P',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
}
