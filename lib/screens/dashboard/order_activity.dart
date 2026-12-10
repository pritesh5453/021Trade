import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../orders/trade_ticket.dart';
import '../orders/trading_account.dart';
import '../../utils/Shared_UI_widgets.dart';

Future<void> showOrderActivity(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final orders = ref.watch(tradingProvider).value?.orders.take(4) ?? [];
          return AccountSheet(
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
