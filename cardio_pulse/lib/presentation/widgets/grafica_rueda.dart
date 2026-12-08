import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/constants/app_theme.dart';

class GraficaRueda extends StatelessWidget {
  final double porcentaje; // 0..1
  const GraficaRueda({super.key, required this.porcentaje});

  @override
  Widget build(BuildContext context) {
    final p = porcentaje.clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: 180,
      height: 180,
      child: CustomPaint(
        painter: _RuedaPainter(p),
        child: Center(
          child: Text('${(p * 100).round()}%',
              style: const TextStyle(
                  fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.carbon)),
        ),
      ),
    );
  }
}

class _RuedaPainter extends CustomPainter {
  final double p;
  _RuedaPainter(this.p);

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 22.0;
    final r = (Offset.zero & size).deflate(grosor / 2);
    Paint pincel(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;
    canvas.drawArc(r, 0, 2 * pi, false, pincel(AppColors.salvia));
    if (p > 0) {
      canvas.drawArc(
          r, -pi / 2, 2 * pi * p, false, pincel(AppColors.naranja)..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(covariant _RuedaPainter old) => old.p != p;
}
