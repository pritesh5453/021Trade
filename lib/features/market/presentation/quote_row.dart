import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../../core/trend_sparkline.dart';
import '../application/market_providers.dart';
import '../domain/stock.dart';

class QuoteColumns extends StatelessWidget {
  const QuoteColumns({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          Expanded(child: Text('STOCK', style: style)),
          Text('MARKET PRICE', style: style),
        ],
      ),
    );
  }
}

class QuoteRow extends StatelessWidget {
  const QuoteRow({
    required this.stock,
    required this.onTap,
    this.leading,
    this.showTrend = false,
    super.key,
  });

  final Stock stock;
  final VoidCallback onTap;
  final Widget? leading;
  final bool showTrend;

  @override
  Widget build(BuildContext context) => Material(
    color: context.deskColors.surface,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              flex: 6,
              child: Row(
                children: [
                  leading ?? StockMark(stock, size: 32),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            stock.symbol,
                            maxLines: 1,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          stock.company,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.deskColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (showTrend)
              Consumer(
                builder: (context, ref, _) {
                  final quote = ref.watch(quoteProvider(stock));
                  return TrendSparkline(
                    values: quote.recentPrices,
                    color: context.deskColors.forChange(quote.change),
                    size: const Size(37, 22),
                  );
                },
              ),
            if (showTrend) const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  Consumer(
                    builder: (context, ref, _) =>
                        _PriceFlash(quote: ref.watch(quoteProvider(stock))),
                  ),
                  _DayChange(stock: stock),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DayChange extends ConsumerWidget {
  const _DayChange({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final change = ref.watch(
      quoteProvider(stock).select((quote) => quote.change),
    );
    return NumberText(
      '${formatPaise(change, signed: true)} '
      '(${formatPercent(change, stock.previousClose)})',
      size: 11,
      weight: FontWeight.w500,
      color: context.deskColors.forChange(change),
    );
  }
}

class _PriceFlash extends StatefulWidget {
  const _PriceFlash({required this.quote});

  final Quote quote;

  @override
  State<_PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<_PriceFlash>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant _PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quote.revision != oldWidget.quote.revision &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    final value = formatPaise(quote.price);
    final colors = context.deskColors;
    final movement = quote.movedUp ? colors.gain : colors.loss;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => NumberText(
        value,
        color: Color.lerp(movement, colors.text, _controller.value)!,
        size: 16,
      ),
    );
  }
}
