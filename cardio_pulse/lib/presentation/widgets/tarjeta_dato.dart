import 'package:flutter/material.dart';
import '../../core/constants/app_theme.dart';

/// Dato resumido: icono, valor grande y etiqueta.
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
    this.colorIcono = AppColors.naranja,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icono, color: colorIcono, size: 22),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.carbon)),
        ),
        Text(etiqueta,
            style: TextStyle(fontSize: 12, color: AppColors.carbon.withOpacity(0.6))),
      ]),
    );
  }
}
