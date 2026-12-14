import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Dato resumido: icono en círculo negro, valor grande y etiqueta.
class TarjetaDato extends StatelessWidget {
  final IconData icono;
  final Color colorIcono;
  final String valor;
  final String etiqueta;
  const TarjetaDato({
    super.key,
    required this.icono,
    required this.valor,
    required this.etiqueta,
    this.colorIcono = AppColors.amarillo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.tarjetaPanel, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(color: AppColors.negro, shape: BoxShape.circle),
          child: Icon(icono, color: colorIcono, size: 18),
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.negro)),
        ),
        const SizedBox(height: 2),
        Text(etiqueta,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.negro.withValues(alpha: 0.6))),
      ]),
    );
  }
}

