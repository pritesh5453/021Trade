import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/money.dart';
import '../domain/stock.dart';

class StockPriceChart extends StatefulWidget {
  const StockPriceChart({required this.points, required this.color, super.key});

  final List<PricePoint> points;
  final Color color;

  @override
  State<StockPriceChart> createState() => _StockPriceChartState();
}

class _StockPriceChartState extends State<StockPriceChart> {
  static const _axisWidth = 59.0;
  int? _selected;

  void _probe(double dx, double width) {
    final points = widget.points;
    final from = points.first.time.millisecondsSinceEpoch;
    final duration = points.last.time.millisecondsSinceEpoch - from;
    final fraction = (dx / math.max(1, width - _axisWidth)).clamp(0, 1);
    final target = from + (duration * fraction).round();
    var index = 0;
    var closest = (points.first.time.millisecondsSinceEpoch - target).abs();
    for (var i = 1; i < points.length; i++) {
      final distance = (points[i].time.millisecondsSinceEpoch - target).abs();
      if (distance < closest) {
        closest = distance;
        index = i;
      }
    }
    if (_selected != index) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) {
      return const SizedBox(
        height: 210,
        child: Center(child: Text('Waiting for prices…')),
      );
    }
    final colors = context.deskColors;
    final locales = MaterialLocalizations.of(context);
    String timeLabel(DateTime date) =>
        locales.formatTimeOfDay(TimeOfDay.fromDateTime(date.toLocal()));
    final selected = _selected == null
        ? null
        : points[math.min(_selected!, points.length - 1)];
    final startTime = points.first.time;
    final endTime = points.last.time;
    final midpoint = startTime.add(endTime.difference(startTime) ~/ 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                selected == null
                    ? 'Tap or drag to inspect a price'
                    : '${timeLabel(selected.time)} · ${formatPaise(selected.price)}',
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
            ),
            if (selected != null)
              IconButton(
                tooltip: 'Clear chart selection',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _selected = null),
                icon: const Icon(Icons.close_rounded, size: 16),
              )
            else
              const SizedBox(height: 40),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (info) =>
                _probe(info.localPosition.dx, constraints.maxWidth),
            onHorizontalDragUpdate: (info) =>
                _probe(info.localPosition.dx, constraints.maxWidth),
            child: Semantics(
              label: 'Price chart. Latest ${formatPaise(points.last.price)}.',
              child: SizedBox(
                height: 197,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ChartPainter(
                    points: points,
                    color: widget.color,
                    colors: colors,
                    selected: selected,
                    axisWidth: _axisWidth,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(right: _axisWidth),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final time in [startTime, midpoint, endTime])
                Flexible(
                  child: Text(
                    timeLabel(time),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.muted, fontSize: 10),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.points,
    required this.color,
    required this.colors,
    required this.axisWidth,
    this.selected,
  });

  final List<PricePoint> points;
  final Color color;
  final DeskColors colors;
  final double axisWidth;
  final PricePoint? selected;

  @override
  void paint(Canvas canvas, Size size) {
    const verticalPadding = 8.0;
    final width = math.max(1.0, size.width - axisWidth);
    final height = size.height - 2 * verticalPadding;
    var low = points.first.price;
    var high = low;
    for (final point in points) {
      low = math.min(low, point.price);
      high = math.max(high, point.price);
    }
    final padding = math.max(1, (high - low) ~/ 8);
    final lowerPrice = low - padding;
    final upperPrice = high + padding;
    final origin = points.first.time.millisecondsSinceEpoch;
    final duration = math.max(
      1,
      points.last.time.millisecondsSinceEpoch - origin,
    );
    Offset position(PricePoint point) => Offset(
      (point.time.millisecondsSinceEpoch - origin) * (width - 2) / duration + 1,
      verticalPadding +
          (upperPrice - point.price) * height / (upperPrice - lowerPrice),
    );

    final grid = Paint()..color = colors.outline;
    for (var i = 0; i <= 4; i++) {
      final y = verticalPadding + height * i / 4;
      final price = upperPrice - (upperPrice - lowerPrice) * i ~/ 4;
      canvas.drawLine(Offset(0, y), Offset(width, y), grid);
      final label = TextPainter(
        text: TextSpan(
          text: formatPaise(price, currency: false),
          style: TextStyle(
            fontSize: 10,
            color: colors.muted,
            fontFeatures: tabularFigures,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: axisWidth - 6);
      label.paint(canvas, Offset(width + 6, y - label.height / 2));
      label.dispose();
    }

    final first = position(points.first);
    final last = position(points.last);
    final line = Path()..moveTo(first.dx, first.dy);
    for (final point in points.skip(1)) {
      final offset = position(point);
      line.lineTo(offset.dx, offset.dy);
    }
    final fill = Path.from(line)
      ..lineTo(last.dx, size.height - verticalPadding)
      ..lineTo(first.dx, size.height - verticalPadding)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .27), color.withValues(alpha: .015)],
        ).createShader(Rect.fromLTWH(0, verticalPadding, width, height)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    final point = selected;
    if (point != null) {
      final mark = position(point);
      final guide = Paint()..color = colors.muted.withValues(alpha: .6);
      canvas.drawLine(
        Offset(mark.dx, verticalPadding),
        Offset(mark.dx, size.height - verticalPadding),
        guide,
      );
      canvas.drawLine(Offset(0, mark.dy), Offset(width, mark.dy), guide);
      canvas.drawCircle(mark, 5, Paint()..color = colors.surface);
      canvas.drawCircle(mark, 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.color != color ||
      oldDelegate.colors != colors ||
      oldDelegate.selected != selected ||
      oldDelegate.axisWidth != axisWidth;
}
