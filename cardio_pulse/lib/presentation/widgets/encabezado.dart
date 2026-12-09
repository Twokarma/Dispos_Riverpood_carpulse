import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

/// Cabecera de pantalla: botón atrás redondo, título grande y subtítulo.
class Encabezado extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final bool atras;
  final List<Widget> acciones;
  const Encabezado({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.atras = true,
    this.acciones = const [],
  });

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final color = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (atras)
            Material(
              color: oscuro ? AppColors.negroClaro : Colors.white,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Get.back(),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.arrow_back, color: color, size: 22),
                ),
              ),
            ),
          const Spacer(),
          ...acciones,
        ]),
        const SizedBox(height: 14),
        Text(titulo,
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, height: 1.05, color: color)),
        if (subtitulo != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(subtitulo!,
                style: TextStyle(fontSize: 14, color: color.withOpacity(0.7))),
          ),
      ]),
    );
  }
}
