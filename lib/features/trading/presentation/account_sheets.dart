import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../holdings/application/holdings_providers.dart';
import '../application/trading_controller.dart';
import 'order_receipt.dart';

Future<void> showWallet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final account = ref.watch(tradingProvider);
      final totals = ref.watch(portfolioTotalsProvider);
      final cash = account.value?.cash;
      final profit = totals.value - totals.invested;
      return _AccountSheet(
        title: 'Wallet',
        children: [
          DeskCard(
            child: Column(
              spacing: 12,
              children: [
                TradeDetail(
                  label: 'Available cash',
                  value: cash == null ? '—' : formatPaise(cash),
                ),
                TradeDetail(
                  label: 'Invested',
                  value: formatPaise(totals.invested),
                ),
                TradeDetail(
                  label: 'Current value',
                  value: formatPaise(totals.value),
                ),
                const Divider(),
                TradeDetail(
                  label: 'Total P&L',
                  value:
                      '${formatPaise(profit, signed: true)} '
                      '(${formatPercent(profit, totals.invested)})',
                ),
              ],
            ),
          ),
        ],
      );
    },
  ),
);

Future<void> showOrderActivity(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final orders = ref.watch(tradingProvider).value?.orders.take(4) ?? [];
          return _AccountSheet(
            title: 'Order activity',
            children: [
              if (orders.isEmpty)
                const EmptyPanel(
                  icon: Icons.notifications_none_rounded,
                  title: 'No recent fills',
                  message: 'Executed market orders will appear here.',
                ),
              for (final order in orders)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: StockMark(order.stock),
                  title: Text('${order.side.label} ${order.stock.symbol}'),
                  subtitle: Text(orderTime(context, order.filledAt)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => OrderReceipt(order: order),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );

class _AccountSheet extends StatelessWidget {
  const _AccountSheet({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: pageGutter.add(const EdgeInsets.only(bottom: 20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: context.deskColors.text),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}
