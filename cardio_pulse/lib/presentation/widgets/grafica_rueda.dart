import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Anillo de riesgo: arco amarillo sobre un fondo rayado, como la tarjeta
/// "Memory status" del diseño. Con [conFondo] se dibuja dentro de su propia
/// tarjeta negra; sin él, se espera que el padre ya sea negro.
class GraficaRueda extends StatelessWidget {
  final double porcentaje; // 0..1
  final bool conFondo;
  final double tamano;
  const GraficaRueda({
    super.key,
    required this.porcentaje,
    this.conFondo = true,
    this.tamano = 180,
  });

  @override
  Widget build(BuildContext context) {
    final p = porcentaje.clamp(0.0, 1.0).toDouble();
    final rueda = SizedBox(
      width: tamano,
      height: tamano,
      child: CustomPaint(
        painter: _RuedaPainter(p),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${(p * 100).round()}%',
                style: const TextStyle(
                    fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white)),
            Text('de riesgo',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.6))),
          ]),
        ),
      ),
    );
    if (!conFondo) return rueda;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22),
      decoration:
          BoxDecoration(color: AppColors.negro, borderRadius: BorderRadius.circular(28)),
      child: Center(child: rueda),
    );
  }
}

class _RuedaPainter extends CustomPainter {
  final double p;
  _RuedaPainter(this.p);

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 26.0;
    const marcas = 56;
    final centro = size.center(Offset.zero);
    final radio = size.width / 2 - grosor / 2;

    // Fondo rayado (marcas radiales).
    final marca = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.butt;
    for (var i = 0; i < marcas; i++) {
      final a = -pi / 2 + 2 * pi * i / marcas;
      final dir = Offset(cos(a), sin(a));
      canvas.drawLine(centro + dir * (radio - grosor / 2 + 2),
          centro + dir * (radio + grosor / 2 - 2), marca);
    }

    // Arco amarillo con el porcentaje.
    if (p > 0) {
      final rect = Rect.fromCircle(center: centro, radius: radio);
      final arco = Paint()
        ..color = AppColors.amarillo
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -pi / 2, 2 * pi * p, false, arco);
    }
  }

  @override
  bool shouldRepaint(covariant _RuedaPainter old) => old.p != p;
}

