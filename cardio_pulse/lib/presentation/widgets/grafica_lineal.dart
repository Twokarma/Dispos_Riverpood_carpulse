import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class GraficaLineal extends StatelessWidget {
  final List<double> datos; // 0..1
  final String etiqueta;
  const GraficaLineal({super.key, required this.datos, required this.etiqueta});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: CustomPaint(painter: _LineaPainter(List.of(datos), etiqueta)),
    );
  }
}

class _LineaPainter extends CustomPainter {
  final List<double> datos;
  final String etiqueta;
  _LineaPainter(this.datos, this.etiqueta);

  @override
  void paint(Canvas canvas, Size size) {
    const margen = 36.0;
    final w = size.width - margen - 16;
    final h = size.height - 30;
    final grid = Paint()..color = AppColors.negro.withValues(alpha: 0.10);
    final linea = Paint()
      ..color = AppColors.negro
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final punto = Paint()..color = AppColors.amarillo;
    final borde = Paint()..color = AppColors.negro;

    void texto(String t, Offset o, {Color? color, bool negrita = false}) {
      final tp = TextPainter(
          text: TextSpan(
              text: t,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: negrita ? FontWeight.w800 : FontWeight.normal,
                  color: color ?? AppColors.negro.withValues(alpha: 0.55))),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, o);
    }

    for (var i = 0; i <= 4; i++) {
      final y = h - h * i / 4;
      canvas.drawLine(Offset(margen, y), Offset(size.width, y), grid);
      texto('${i * 25}%', Offset(0, y - 6));
    }
    if (datos.length < 2) return;

    final paso = w / (datos.length - 1);
    final pts = [
      for (var i = 0; i < datos.length; i++)
        Offset(margen + paso * i, h - h * datos[i].clamp(0.0, 1.0).toDouble())
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, linea);
    for (var i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], 8, borde);
      canvas.drawCircle(pts[i], 5.5, punto);
      texto('$etiqueta ${i + 1}', Offset(pts[i].dx - 12, h + 10));
    }
    // Valor del chequeo más reciente
    texto('${(datos.last * 100).round()}%',
        Offset(pts.last.dx - 12, max(0, pts.last.dy - 26)),
        color: AppColors.negro, negrita: true);
  }

  @override
  bool shouldRepaint(covariant _LineaPainter old) => true;
}

