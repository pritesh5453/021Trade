import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../../core/trend_sparkline.dart';
import '../../market/domain/stock.dart';
import '../../market/presentation/quote_row.dart';
import '../../market/presentation/stock_detail_screen.dart';
import '../../trading/presentation/account_sheets.dart';
import '../application/market_benchmarks.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    required this.onBrowseMarket,
    required this.onWatchlists,
    required this.onHoldings,
    required this.onOrders,
    super.key,
  });

  final VoidCallback onBrowseMarket;
  final VoidCallback onWatchlists;
  final VoidCallback onHoldings;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final greeting = switch (DateTime.now().hour) {
      >= 5 && < 12 => 'Good morning',
      >= 12 && < 17 => 'Good afternoon',
      _ => 'Good evening',
    };
    return ListView(
      key: const PageStorageKey('dashboard'),
      padding: pageGutter.add(const EdgeInsets.only(top: 18, bottom: 16)),
      children: [
        Text(
          '$greeting, Pritesh',
          style: Theme.of(
            context,
          ).textTheme.headlineLarge?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 5),
        Row(
          spacing: 6,
          children: [
            Icon(Icons.circle, size: 7, color: colors.gain),
            Flexible(
              child: Text(
                'Market is live · Simulated',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          spacing: 10,
          children: [
            for (final index in MarketBenchmark.values)
              Expanded(child: _BenchmarkCard(index: index)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 7,
          children: [
            Expanded(
              child: _Shortcut(
                'Watchlist',
                Icons.bookmark_border_rounded,
                onWatchlists,
              ),
            ),
            Expanded(
              child: _Shortcut(
                'Holdings',
                Icons.work_outline_rounded,
                onHoldings,
              ),
            ),
            Expanded(
              child: _Shortcut('Orders', Icons.receipt_long_outlined, onOrders),
            ),
            Expanded(
              child: _Shortcut(
                'Wallet',
                Icons.account_balance_wallet_outlined,
                () => showWallet(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: Text(
                'Market overview',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton.icon(
              onPressed: onBrowseMarket,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.chevron_right_rounded, size: 17),
              label: const Text('All stocks'),
              style: TextButton.styleFrom(foregroundColor: colors.blue),
            ),
          ],
        ),
        Material(
          color: colors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: BorderSide(color: colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final stock in Stock.values.take(5)) ...[
                if (stock != Stock.values.first) const Divider(),
                QuoteRow(
                  key: ValueKey(stock),
                  stock: stock,
                  showTrend: true,
                  onTap: () => openStockDetail(context, stock),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _BenchmarkCard extends ConsumerWidget {
  const _BenchmarkCard({required this.index});

  final MarketBenchmark index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(marketBenchmarkProvider(index));
    final change = data.level - index.previousClose;
    final color = context.deskColors.forChange(change);
    return Tooltip(
      message: 'Simulated ${index.label} benchmark',
      child: DeskCard(
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              index.label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            NumberText(
              formatPaise(data.level, currency: false),
              size: 22,
              weight: FontWeight.w800,
              alignment: Alignment.centerLeft,
            ),
            NumberText(
              '${formatPaise(change, signed: true, currency: false)} '
              '(${formatPercent(change, index.previousClose)})',
              size: 12,
              color: color,
              alignment: Alignment.centerLeft,
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (_, constraints) => TrendSparkline(
                values: data.history,
                color: color,
                size: Size(constraints.maxWidth, 32),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.label, this.icon, this.onTap);

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Column(
            spacing: 5,
            children: [
              Icon(icon, color: colors.blue, size: 24),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
