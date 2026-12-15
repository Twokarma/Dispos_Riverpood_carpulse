import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CampoCombo extends StatelessWidget {
  const CampoCombo({
    super.key,
    required this.controller,
    required this.opciones,
    required this.etiqueta,
    required this.icono,
    this.maxCaracteres,
    this.errorText,
    this.focusNode,
  });

  final TextEditingController controller;
  final List<String> opciones;
  final String etiqueta;
  final IconData icono;
  final int? maxCaracteres;

  /// Mensaje de error bajo el campo (null = sin error).
  final String? errorText;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return DropdownMenu<String>(
      controller: controller,
      focusNode: focusNode,
      expandedInsets: EdgeInsets.zero, // ocupa todo el ancho
      menuHeight: 280,
      label: Text(etiqueta),
      leadingIcon: Icon(icono),
      errorText: errorText,
      enableFilter: true, // filtra al escribir
      requestFocusOnTap: true, // permite escribir en el celular
      inputDecorationTheme: Theme.of(context).inputDecorationTheme,
      inputFormatters: [
        if (maxCaracteres != null)
          LengthLimitingTextInputFormatter(maxCaracteres),
      ],
      dropdownMenuEntries: [
        for (final o in opciones) DropdownMenuEntry(value: o, label: o),
      ],
    );
  }
}
