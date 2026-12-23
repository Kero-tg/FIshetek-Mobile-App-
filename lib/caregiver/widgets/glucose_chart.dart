import 'package:flutter/material.dart';
import '../theme/caregiver_theme.dart';

/// Glucose line chart drawn with CustomPaint (no chart package needed).
class GlucoseChart extends StatelessWidget {
  const GlucoseChart({
    super.key,
    required this.values,
    required this.labels,
    this.high = 250,
    this.targetLow = 80,
    this.targetHigh = 130,
  });

  final List<double> values;
  final List<String> labels;
  final double high;
  final double targetLow;
  final double targetHigh;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 200,
        width: double.infinity,
        child: CustomPaint(
          painter: _GlucosePainter(values, labels, high, targetLow, targetHigh),
        ),
      );
}

class _GlucosePainter extends CustomPainter {
  _GlucosePainter(this.values, this.labels, this.high, this.tLow, this.tHigh);
  final List<double> values;
  final List<String> labels;
  final double high, tLow, tHigh;

  static const double maxY = 300;

  void _text(Canvas c, String s, Offset o,
      {double size = 10, Color color = CareColors.text, FontWeight w = FontWeight.w600,
      bool alignRight = false, bool centerX = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: careText(size, weight: w, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = o.dx;
    if (alignRight) dx -= tp.width;
    if (centerX) dx -= tp.width / 2;
    tp.paint(c, Offset(dx, o.dy - tp.height / 2));
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p) {
    const dash = 6.0, gap = 4.0;
    var x = a.dx;
    while (x < b.dx) {
      c.drawLine(Offset(x, a.dy), Offset((x + dash).clamp(a.dx, b.dx), a.dy), p);
      x += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, right = 58.0, top = 8.0, bottom = 24.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    double y(double v) => top + h * (1 - v.clamp(0, maxY) / maxY);

    // y-axis labels
    final ticks = <double>{0, tLow, tHigh, 200, high, maxY}.toList()..sort();
    for (final t in ticks) {
      _text(canvas, t.toStringAsFixed(0), Offset(left - 8, y(t)), alignRight: true);
    }

    // top grid line (300)
    canvas.drawLine(Offset(left, y(maxY)), Offset(left + w, y(maxY)),
        Paint()..color = const Color(0xFFD8DDE0)..strokeWidth = 1);

    // target band
    canvas.drawRect(
      Rect.fromLTRB(left, y(tHigh), left + w, y(tLow)),
      Paint()..color = const Color.fromRGBO(40, 167, 100, 0.22),
    );
    _text(canvas, 'Target', Offset(left + w + 6, y((tLow + tHigh) / 2) - 6),
        color: CareColors.primary, w: FontWeight.w700);
    _text(canvas, '${tLow.toInt()}–${tHigh.toInt()}', Offset(left + w + 6, y((tLow + tHigh) / 2) + 6),
        color: CareColors.primary, w: FontWeight.w700);

    // high threshold
    _dashed(canvas, Offset(left, y(high)), Offset(left + w, y(high)),
        Paint()..color = CareColors.red..strokeWidth = 1.6);
    _text(canvas, high.toStringAsFixed(0), Offset(left + w + 6, y(high)),
        color: CareColors.red, w: FontWeight.w700);

    if (values.isEmpty) return;
    final n = values.length;
    Offset pt(int i) => Offset(n == 1 ? left + w / 2 : left + w * i / (n - 1), y(values[i]));

    // smooth line
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < n; i++) {
      final p0 = pt(i - 1), p1 = pt(i);
      final mx = (p0.dx + p1.dx) / 2;
      path.cubicTo(mx, p0.dy, mx, p1.dy, p1.dx, p1.dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = CareColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2);

    // dots (skip when dense)
    if (n <= 14) {
      final dot = Paint()..color = CareColors.primary;
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(pt(i), 4, dot);
      }
    }

    // x labels
    final step = n <= 7 ? 1 : (n / 6).ceil();
    for (var i = 0; i < n; i += step) {
      if (i < labels.length) {
        _text(canvas, labels[i], Offset(pt(i).dx, size.height - 8),
            size: 9.5, color: CareColors.gray, centerX: true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlucosePainter old) =>
      old.values != values || old.high != high || old.tLow != tLow || old.tHigh != tHigh;
}
