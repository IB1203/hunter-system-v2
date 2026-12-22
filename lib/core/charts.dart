import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// A small line chart with a soft glow, used for lifts and body weight.
/// Values are plotted left to right. Needs at least two points to draw a line.
class MiniLineChart extends StatelessWidget {
  const MiniLineChart({
    super.key,
    required this.values,
    this.color = Hx.mana,
    this.height = 120,
    this.semanticLabel,
  });

  final List<double> values;
  final Color color;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? 'Chart of ${values.length} values',
      image: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _LinePainter(values, color)),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (values.length < 2) {
      if (values.length == 1) {
        canvas.drawCircle(Offset(size.width / 2, size.height / 2), 4, Paint()..color = color);
      }
      return;
    }
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = hi - lo < 0.001 ? 1.0 : hi - lo;
    const pad = 8.0;
    Offset pt(int i) => Offset(
          pad + (size.width - 2 * pad) * i / (values.length - 1),
          size.height - pad - (size.height - 2 * pad) * (values[i] - lo) / span,
        );
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < values.length; i++) {
      final a = pt(i - 1);
      final b = pt(i);
      final mid = (a.dx + b.dx) / 2;
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(path)
      ..lineTo(pt(values.length - 1).dx, size.height)
      ..lineTo(pt(0).dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.30), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = color.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.drawCircle(pt(values.length - 1), 4.5, Paint()..color = Colors.white);
    canvas.drawCircle(pt(values.length - 1), 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.values != values || old.color != color;
}
