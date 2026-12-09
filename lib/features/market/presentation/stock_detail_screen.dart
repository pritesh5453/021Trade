import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../trading/domain/trading_account.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/market_providers.dart';
import '../domain/stock.dart';
import 'stock_price_chart.dart';

Future<void> openStockDetail(BuildContext context, Stock stock) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => StockDetailScreen(stock: stock)),
    );

enum _PriceRange {
  fifteenMinutes('15m', Duration(minutes: 15)),
  oneHour('1h', Duration(hours: 1)),
  oneDay('1D', Duration(days: 1));

  const _PriceRange(this.label, this.duration);

  final String label;
  final Duration duration;
}

class StockDetailScreen extends ConsumerStatefulWidget {
  const StockDetailScreen({required this.stock, super.key});

  final Stock stock;

  @override
  ConsumerState<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends ConsumerState<StockDetailScreen> {
  var _range = _PriceRange.fifteenMinutes;

  @override
  Widget build(BuildContext context) {
    final stock = widget.stock;
    final colors = context.deskColors;
    final quote = ref.watch(quoteProvider(stock));
    final history = quote.history;
    final end = history.lastOrNull?.time ?? DateTime.now();
    final cutoff = end.subtract(_range.duration);
    final points = history
        .skipWhile((point) => point.time.isBefore(cutoff))
        .toList();
    final rangePrices = points.isEmpty
        ? [quote.price]
        : points.map((point) => point.price);
    final low = rangePrices.reduce(math.min);
    final high = rangePrices.reduce(math.max);
    final changeColor = colors.forChange(quote.change);
    return Scaffold(
      appBar: AppBar(title: Text(stock.symbol)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ContentWidth(
          child: ListView(
            padding: pageGutter.add(const EdgeInsets.only(top: 5, bottom: 20)),
            children: [
              Row(
                children: [
                  StockMark(stock, size: 45),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stock.company,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          'NSE equity · Simulated',
                          style: TextStyle(color: colors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              NumberText(
                formatPaise(quote.price),
                size: 32,
                alignment: Alignment.centerLeft,
              ),
              const SizedBox(height: 4),
              NumberText(
                '${formatPaise(quote.change, signed: true)} '
                '(${formatPercent(quote.change, stock.previousClose)}) today',
                color: changeColor,
                alignment: Alignment.centerLeft,
              ),
              const SizedBox(height: 16),
              DeskCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Price chart',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 7,
                      children: [
                        for (final range in _PriceRange.values)
                          ChoiceChip(
                            label: Text(range.label),
                            showCheckmark: false,
                            selected: range == _range,
                            onSelected: (_) => setState(() => _range = range),
                          ),
                      ],
                    ),
                    StockPriceChart(
                      key: ValueKey(_range),
                      points: points,
                      color: changeColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DeskCard(
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(child: _QuoteMetric('Range low', low)),
                    Expanded(child: _QuoteMetric('Range high', high)),
                    Expanded(
                      child: _QuoteMetric(
                        'Previous close',
                        stock.previousClose,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: colors.surface,
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentWidth),
              child: Padding(
                padding: pageGutter.add(
                  const EdgeInsets.symmetric(vertical: 10),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => openTradeTicket(context, stock),
                        child: const Text('Buy'),
                      ),
                    ),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => openTradeTicket(
                          context,
                          stock,
                          side: OrderSide.sell,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.loss,
                          foregroundColor: colors.onLoss,
                        ),
                        child: const Text('Sell'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuoteMetric extends StatelessWidget {
  const _QuoteMetric(this.label, this.paisa);

  final String label;
  final int paisa;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 5,
    children: [
      Text(
        label,
        style: TextStyle(color: context.deskColors.muted, fontSize: 11),
      ),
      NumberText(formatPaise(paisa), alignment: Alignment.centerLeft),
    ],
  );
}
