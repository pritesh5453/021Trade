import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../application/market_providers.dart';
import '../domain/stock.dart';

class QuoteColumns extends StatelessWidget {
  const QuoteColumns({this.trailingWidth = 0, super.key});

  final double trailingWidth;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          Expanded(flex: 15, child: Text('STOCK', style: style)),
          const SizedBox(width: 8),
          Expanded(
            flex: 8,
            child: Text('LTP (₹)', style: style, textAlign: TextAlign.right),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 8,
            child: Text('CHANGE', style: style, textAlign: TextAlign.right),
          ),
          SizedBox(width: trailingWidth),
        ],
      ),
    );
  }
}

class QuoteRow extends StatelessWidget {
  const QuoteRow({
    required this.stock,
    required this.onTap,
    this.trailing,
    super.key,
  });

  final Stock stock;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Material(
    color: DeskColors.surface,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Expanded(
              flex: 15,
              child: Row(
                children: [
                  StockMark(stock),
                  const SizedBox(width: 9),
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
                          style: const TextStyle(
                            color: DeskColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 8,
              child: Consumer(
                builder: (context, ref, _) =>
                    _PriceFlash(quote: ref.watch(quoteProvider(stock))),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(flex: 8, child: _DayChange(stock: stock)),
            ?trailing,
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
    final color = DeskColors.forChange(change);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NumberText(
          formatPercent(change, stock.previousClose),
          size: 13,
          color: color,
        ),
        NumberText(
          formatPaise(change, signed: true),
          size: 11,
          weight: FontWeight.w500,
          color: color,
        ),
      ],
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
    final value = formatPaise(quote.price, currency: false);
    final movement = quote.movedUp ? DeskColors.gain : DeskColors.loss;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => NumberText(
        value,
        color: Color.lerp(movement, DeskColors.text, _controller.value)!,
      ),
    );
  }
}
