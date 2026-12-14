import 'package:app_cardibascular/core/router/app_routes.dart' show Routes;
import 'package:flutter/material.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';

/// Barra inferior flotante en forma de píldora negra con botones circulares.
/// El botón activo se muestra en amarillo.
class BarraInferior extends StatelessWidget {
  /// 0 = Inicio, 1 = Gráficas.
  final int actual;
  const BarraInferior({super.key, this.actual = 0});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 14),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.negro,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _Boton(
              icono: Icons.home_rounded,
              etiqueta: 'Inicio',
              activo: actual == 0,
              onTap: () {
                if (actual != 0) Navigator.of(context).popUntil(ModalRoute.withName(Routes.home));
              },
            ),
            _Boton(
              icono: Icons.add_rounded,
              etiqueta: 'Nuevo chequeo',
              activo: false,
              destacado: true,
              onTap: () => Navigator.of(context).pushNamed(Routes.evaluacion),
            ),
            _Boton(
              icono: Icons.show_chart_rounded,
              etiqueta: 'Gráficas',
              activo: actual == 1,
              onTap: () {
                if (actual != 1) Navigator.of(context).pushNamed(Routes.graficas);
              },
            ),
          ]),
        ),
      ),
    );
  }
}

class _Boton extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final bool activo;
  final bool destacado;
  final VoidCallback onTap;
  const _Boton({
    required this.icono,
    required this.etiqueta,
    required this.activo,
    required this.onTap,
    this.destacado = false,
  });

  @override
  Widget build(BuildContext context) {
    final fondo = activo || destacado ? AppColors.amarillo : AppColors.negroClaro;
    final colorIcono = activo || destacado ? AppColors.negro : AppColors.textoClaro;
    return Semantics(
      button: true,
      label: etiqueta,
      child: Tooltip(
        message: etiqueta,
        child: Material(
          color: fondo,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 52,
              height: 52,
              child: Icon(icono, color: colorIcono, size: destacado ? 30 : 24),
            ),
          ),
        ),
      ),
    );
  }
}


