import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/desk_widgets.dart';
import '../../../core/money.dart';
import '../../trading/presentation/trade_ticket.dart';
import '../application/market_overview.dart';
import '../application/market_providers.dart';
import '../domain/stock.dart';

class MarketSnapshot extends ConsumerWidget {
  const MarketSnapshot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(marketOverviewProvider);
    final cards = [
      _BreadthCard(
        advancing: overview.advancing,
        declining: overview.declining,
      ),
      _MoverCard(stock: overview.topGainer, gains: true),
      _MoverCard(stock: overview.topLoser, gains: false),
    ];
    final scrollBehavior = ScrollConfiguration.of(context);
    return SizedBox(
      height: 148,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth >= 540
              ? (constraints.maxWidth - pageGutter.horizontal - 24) / 3
              : 165.0;
          return ScrollConfiguration(
            behavior: scrollBehavior.copyWith(
              dragDevices: {
                ...scrollBehavior.dragDevices,
                PointerDeviceKind.mouse,
              },
            ),
            child: ListView.separated(
              key: const PageStorageKey('market-snapshot'),
              scrollDirection: Axis.horizontal,
              padding: pageGutter,
              itemCount: cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) =>
                  SizedBox(width: width, child: cards[index]),
            ),
          );
        },
      ),
    );
  }
}

class _BreadthCard extends StatelessWidget {
  const _BreadthCard({required this.advancing, required this.declining});

  final int advancing;
  final int declining;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return _SnapshotCard(
      label: 'NSE BREADTH',
      icon: Icons.bar_chart_rounded,
      accent: colors.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(child: _BreadthCount(advancing, 'Up', colors.gain)),
              Expanded(child: _BreadthCount(declining, 'Down', colors.loss)),
            ],
          ),
          Semantics(
            label:
                '$advancing advancing, $declining declining, '
                '${Stock.values.length - advancing - declining} flat',
            child: Row(
              spacing: 3,
              children: [
                for (var index = 0; index < Stock.values.length; index++)
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: index < advancing
                            ? colors.gain
                            : index >= Stock.values.length - declining
                            ? colors.loss
                            : colors.outline,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreadthCount extends StatelessWidget {
  const _BreadthCount(this.count, this.label, this.color);

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      NumberText(
        '$count',
        color: color,
        size: 23,
        alignment: Alignment.centerLeft,
      ),
      Text(
        label,
        style: TextStyle(color: context.deskColors.muted, fontSize: 12),
      ),
    ],
  );
}

class _MoverCard extends ConsumerWidget {
  const _MoverCard({required this.stock, required this.gains});

  final Stock? stock;
  final bool gains;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stock = this.stock;
    final colors = context.deskColors;
    final quote = stock == null ? null : ref.watch(quoteProvider(stock));
    final accent = gains ? colors.gain : colors.loss;
    return _SnapshotCard(
      label: gains ? 'TOP GAINER' : 'TOP LOSER',
      icon: gains ? Icons.north_east_rounded : Icons.south_east_rounded,
      accent: accent,
      onTap: stock == null ? null : () => openTradeTicket(context, stock),
      child: quote == null
          ? Align(
              alignment: Alignment.centerLeft,
              child: Text(
                gains ? 'No stocks up' : 'No stocks down',
                style: TextStyle(color: colors.muted),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  quote.stock.symbol,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NumberText(
                            formatPaise(quote.price),
                            size: 18,
                            alignment: Alignment.centerLeft,
                          ),
                          NumberText(
                            formatPercent(
                              quote.change,
                              quote.stock.previousClose,
                            ),
                            size: 12,
                            alignment: Alignment.centerLeft,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: CustomPaint(
                        size: const Size(42, 27),
                        painter: _Sparkline(quote.recentPrices, accent),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  const _SnapshotCard({
    required this.label,
    required this.icon,
    required this.accent,
    required this.child,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.deskColors;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: colors.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 16, color: accent),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sparkline extends CustomPainter {
  const _Sparkline(this.prices, this.color);

  final List<int> prices;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (prices.isEmpty) return;
    final low = prices.reduce(math.min);
    final high = prices.reduce(math.max);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (high == low) {
      final center = size.height / 2;
      canvas.drawLine(
        Offset(1, center),
        Offset(size.width - 1, center),
        stroke,
      );
      return;
    }

    final line = Path();
    for (var index = 0; index < prices.length; index++) {
      final x = 1 + index * (size.width - 2) / (prices.length - 1);
      final y = 2 + (high - prices[index]) * (size.height - 4) / (high - low);
      if (index == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }
    final area = Path.from(line)
      ..lineTo(size.width - 1, size.height)
      ..lineTo(1, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: .10));
    canvas.drawPath(line, stroke);
  }

  @override
  bool shouldRepaint(_Sparkline oldDelegate) =>
      oldDelegate.prices != prices || oldDelegate.color != color;
}
