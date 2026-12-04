import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Gráfica de barras agrupadas: ingresos vs. egresos.
class IncomeExpenseChart extends StatelessWidget {
  const IncomeExpenseChart({
    super.key,
    required this.labels,
    required this.income,
    required this.expenses,
    this.height = 240,
  });
  final List<String> labels;
  final List<double> income;
  final List<double> expenses;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: const [
            _Legend(color: AppColors.tealLight, text: 'Ingresos'),
            SizedBox(width: 16),
            _Legend(color: Color(0xFFB8C7C7), text: 'Egresos'),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarPainter(labels, income, expenses),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12.5)),
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.labels, this.income, this.expenses);
  final List<String> labels;
  final List<double> income;
  final List<double> expenses;

  void _label(Canvas canvas, String s, Offset o, {bool center = false, bool right = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = o.dx;
    if (center) dx -= tp.width / 2;
    if (right) dx -= tp.width;
    tp.paint(canvas, Offset(dx, o.dy - tp.height / 2));
  }

  String _short(double v) {
    if (v >= 1000) {
      final k = v / 1000;
      return '${k.toStringAsFixed(k == k.roundToDouble() ? 0 : 1)}k';
    }
    return v.toStringAsFixed(0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 46.0, bottom = 24.0, top = 8.0, rightPad = 8.0;
    final chartW = size.width - left - rightPad;
    final chartH = size.height - bottom - top;

    var maxV = 0.0;
    for (final v in income) {
      maxV = math.max(maxV, v);
    }
    for (final v in expenses) {
      maxV = math.max(maxV, v);
    }
    if (maxV <= 0) maxV = 100;
    final mag = math.pow(10, (math.log(maxV) / math.ln10).floor()).toDouble();
    final niceMax = (maxV / mag).ceil() * mag;

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = top + chartH * (1 - i / 4);
      canvas.drawLine(Offset(left, y), Offset(left + chartW, y), grid);
      _label(canvas, _short(niceMax * i / 4), Offset(left - 6, y), right: true);
    }

    final n = labels.length;
    if (n == 0) return;
    final groupW = chartW / n;
    final barW = math.min(groupW * 0.28, 24.0);
    final incPaint = Paint()..color = AppColors.tealLight;
    final expPaint = Paint()..color = const Color(0xFFB8C7C7);

    for (var i = 0; i < n; i++) {
      final cx = left + groupW * i + groupW / 2;
      final inc = i < income.length ? income[i] : 0.0;
      final exp = i < expenses.length ? expenses[i] : 0.0;
      final hi = chartH * (inc / niceMax);
      final he = chartH * (exp / niceMax);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW - 1, top + chartH - hi, barW, hi),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        incPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx + 1, top + chartH - he, barW, he),
          topLeft: const Radius.circular(3),
          topRight: const Radius.circular(3),
        ),
        expPaint,
      );
      _label(canvas, labels[i], Offset(cx, top + chartH + 13), center: true);
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter old) =>
      old.labels != labels || old.income != income || old.expenses != expenses;
}