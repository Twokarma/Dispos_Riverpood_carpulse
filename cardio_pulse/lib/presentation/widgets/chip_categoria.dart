import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

Color colorCategoria(String c) => AppColors.categoria(c);

/// Etiqueta en forma de píldora con el color de la categoría.
class ChipCategoria extends StatelessWidget {
  final String categoria;
  const ChipCategoria(this.categoria, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = colorCategoria(categoria);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c),
      ),
      child: Text(categoria.isEmpty ? '—' : categoria.toUpperCase(),
          style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}

