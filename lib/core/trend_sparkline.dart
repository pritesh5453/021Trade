import 'dart:math' as math;

import 'package:flutter/material.dart';

class TrendSparkline extends StatelessWidget {
  const TrendSparkline({
    required this.values,
    required this.color,
    required this.size,
    super.key,
  });

  final List<int> values;
  final Color color;
  final Size size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: size, painter: _SparklinePainter(values, color)),
  );
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter(this.values, this.color);

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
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
    for (var index = 0; index < values.length; index++) {
      final x = 1 + index * (size.width - 2) / (values.length - 1);
      final y = 2 + (high - values[index]) * (size.height - 4) / (high - low);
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
  bool shouldRepaint(_SparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
