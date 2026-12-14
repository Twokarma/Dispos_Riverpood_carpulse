import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import 'encabezado.dart';

/// Pantalla negra con encabezado y un panel amarillo redondeado que contiene la lista.
/// Es la misma estructura que usan Gráficas, Cuenta, Reportes y Consulta.
class PanelPantalla extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final Widget? boton;

  const PanelPantalla({
    super.key,
    required this.titulo,
    this.subtitulo,
    required this.children,
    this.onRefresh,
    this.boton,
  });

  @override
  Widget build(BuildContext context) {
    final lista = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
      children: children,
    );
    return Theme(
      data: AppTheme.oscuro(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: AppColors.negro,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              Encabezado(titulo: titulo, subtitulo: subtitulo),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(top: 12),
                  decoration: const BoxDecoration(
                      color: AppColors.panel,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                    child: onRefresh == null
                        ? lista
                        : RefreshIndicator(
                            color: AppColors.negro,
                            backgroundColor: AppColors.amarillo,
                            onRefresh: onRefresh!,
                            child: lista),
                  ),
                ),
              ),
            ]),
          ),
          bottomNavigationBar: boton == null
              ? null
              : Container(
                  color: AppColors.negro,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  child: SafeArea(top: false, child: boton!),
                ),
        ),
      ),
    );
  }
}

/// Tarjeta amarilla clara con título, usada dentro de [PanelPantalla].
class TarjetaPanel extends StatelessWidget {
  final String titulo;
  final Widget hijo;
  final IconData? icono;
  const TarjetaPanel({super.key, required this.titulo, required this.hijo, this.icono});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration:
          BoxDecoration(color: AppColors.tarjetaPanel, borderRadius: BorderRadius.circular(28)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (icono != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration:
                  const BoxDecoration(color: AppColors.negro, shape: BoxShape.circle),
              child: Icon(icono, color: AppColors.amarillo, size: 19),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(titulo,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.negro)),
          ),
        ]),
        const SizedBox(height: 14),
        hijo,
      ]),
    );
  }
}

/// Texto secundario dentro de las tarjetas.
class NotaPanel extends StatelessWidget {
  final String texto;
  const NotaPanel(this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Text(texto,
      style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.negro.withValues(alpha: 0.65)));
}

