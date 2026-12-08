import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Cabecera de pantalla: flecha atrás, título grande y subtítulo.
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
    final color = Theme.of(context).colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (atras)
            IconButton(
                icon: Icon(Icons.arrow_back, color: color), onPressed: () => Get.back()),
          const Spacer(),
          ...acciones,
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(titulo,
              style: TextStyle(
                  fontSize: 32, fontWeight: FontWeight.w800, height: 1.05, color: color)),
        ),
        if (subtitulo != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: Text(subtitulo!,
                style: TextStyle(fontSize: 14, color: color.withOpacity(0.7))),
          ),
      ]),
    );
  }
}
