import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../domain/trading_account.dart';

String orderTime(BuildContext context, DateTime timestamp) {
  final localizations = MaterialLocalizations.of(context);
  final local = timestamp.toLocal();
  return '${localizations.formatShortDate(local)} · '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

class OrderReceipt extends StatelessWidget {
  const OrderReceipt({required this.order, super.key});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order receipt')),
    body: SafeArea(
      child: ContentWidth(
        child: ListView(
          padding: pageGutter.add(const EdgeInsets.symmetric(vertical: 24)),
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 58,
              color: DeskColors.gain,
            ),
            const SizedBox(height: 16),
            Text(
              'Order filled',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 7),
            Text(
              '${order.side.label} · ${order.stock.symbol} · Market',
              textAlign: TextAlign.center,
              style: const TextStyle(color: DeskColors.muted),
            ),
            const SizedBox(height: 24),
            DeskCard(
              child: Column(
                spacing: 13,
                children: [
                  TradeDetail(label: 'Order', value: '#${order.id}'),
                  TradeDetail(
                    label: 'Filled at',
                    value: orderTime(context, order.filledAt),
                  ),
                  TradeDetail(label: 'Quantity', value: '${order.quantity}'),
                  TradeDetail(
                    label: 'Fill price',
                    value: formatPaise(order.price),
                  ),
                  const Divider(),
                  TradeDetail(
                    label: 'Order value',
                    value: formatPaise(order.value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    ),
  );
}

class TradeDetail extends StatelessWidget {
  const TradeDetail({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: const TextStyle(color: DeskColors.muted)),
      ),
      const SizedBox(width: 12),
      Flexible(child: NumberText(value)),
    ],
  );
}
