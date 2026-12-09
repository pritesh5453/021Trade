import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../../core/trend_sparkline.dart';
import '../../holdings/application/holdings_providers.dart';
import '../../market/domain/stock.dart';
import '../../market/presentation/quote_row.dart';
import '../../trading/application/trading_controller.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/portfolio_trend.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({required this.onBrowseMarket, super.key});

  final VoidCallback onBrowseMarket;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    final hour = DateTime.now().hour;
    final greeting = switch (hour) {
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
          ).textTheme.headlineLarge?.copyWith(fontSize: 25),
        ),
        const SizedBox(height: 5),
        Row(
          spacing: 6,
          children: [
            Icon(Icons.circle, size: 7, color: colors.gain),
            Text(
              'Live simulated market',
              style: TextStyle(color: colors.muted),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const _AccountSummary(),
        const SizedBox(height: 22),
        Text('Market overview', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 9),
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
                QuoteRow(
                  key: ValueKey(stock),
                  stock: stock,
                  showTrend: true,
                  onTap: () => openTradeTicket(context, stock),
                ),
                const Divider(),
              ],
              TextButton.icon(
                onPressed: onBrowseMarket,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: Text('View all ${Stock.values.length} stocks'),
                style: TextButton.styleFrom(foregroundColor: colors.blue),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountSummary extends ConsumerWidget {
  const _AccountSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(tradingProvider);
    if (account.hasError) {
      return LoadError(
        message: 'Your account balance could not be restored.',
        retry: () => ref.invalidate(tradingProvider),
      );
    }
    final totals = ref.watch(portfolioTotalsProvider);
    final points = ref.watch(portfolioTrendProvider);
    final colors = context.deskColors;
    final cash = account.value?.cash;
    final profit = totals.value - totals.invested;
    final trendColor = colors.forChange(profit);
    return DeskCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 13, 10, 11),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: _AccountMetric(
                    label: 'Balance',
                    value: cash,
                    icon: Icons.account_balance_wallet_outlined,
                    color: colors.blue,
                  ),
                ),
                Expanded(
                  child: _AccountMetric(
                    label: 'Invested',
                    value: cash == null ? null : totals.invested,
                    icon: Icons.layers_outlined,
                    color: colors.blue,
                  ),
                ),
                Expanded(
                  child: _AccountMetric(
                    label: 'Current value',
                    value: cash == null ? null : totals.value,
                    icon: Icons.bar_chart_rounded,
                    color: colors.gain,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        'Total P&L',
                        style: TextStyle(color: colors.muted, fontSize: 12),
                      ),
                      NumberText(
                        cash == null
                            ? '—'
                            : '${formatPaise(profit, signed: true)} '
                                  '(${formatPercent(profit, totals.invested)})',
                        color: trendColor,
                        size: 16,
                        alignment: Alignment.centerLeft,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                TrendSparkline(
                  size: const Size(83, 32),
                  values: points,
                  color: trendColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountMetric extends StatelessWidget {
  const _AccountMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int? value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    return Column(
      children: [
        Container(
          width: 35,
          height: 26,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(height: 5),
        NumberText(
          value == null ? '—' : formatPaise(value),
          size: 14,
          weight: FontWeight.w800,
          alignment: Alignment.center,
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: context.deskColors.muted, fontSize: 11),
        ),
      ],
    );
  }
}
