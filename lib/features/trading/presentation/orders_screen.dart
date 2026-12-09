import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../application/trading_controller.dart';
import '../domain/trading_account.dart';
import 'order_receipt.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(tradingProvider);
    final orders = account.value?.orders ?? [];
    return CustomScrollView(
      key: const PageStorageKey('orders'),
      slivers: [
        SliverPadding(
          padding: pageGutter,
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeading('Order history', 'Completed market orders'),
                if (account.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (account.hasError)
                  LoadError(
                    message: 'Your order history could not be restored.',
                    retry: () => ref.invalidate(tradingProvider),
                  )
                else ...[
                  DeskCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AVAILABLE CASH',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 5),
                        NumberText(
                          formatPaise(account.requireValue.cash),
                          size: 27,
                          alignment: Alignment.centerLeft,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (orders.isEmpty)
                    const EmptyPanel(
                      icon: Icons.receipt_long_outlined,
                      title: 'No orders yet',
                      message: 'Filled buys and sells will appear here.',
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Fills',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        if (orders.isNotEmpty)
          SliverPadding(
            padding: pageGutter.add(const EdgeInsets.only(bottom: 16)),
            sliver: SliverList.separated(
              itemCount: orders.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final order = orders[index];
                return _OrderRow(key: ValueKey(order.id), order: order);
              },
            ),
          ),
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, super.key});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) => Material(
    color: context.deskColors.surface,
    child: ListTile(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => OrderReceipt(order: order)),
      ),
      leading: StockMark(order.stock),
      title: Text(order.stock.symbol),
      subtitle: Text(
        '${order.side.label} · ${order.quantity} shares\n'
        '${orderTime(context, order.filledAt)}',
        style: TextStyle(color: context.deskColors.muted, fontSize: 12),
      ),
      isThreeLine: true,
      trailing: NumberText(
        formatPaise(order.value),
        color: order.side == OrderSide.buy
            ? context.deskColors.gain
            : context.deskColors.loss,
      ),
    ),
  );
}
