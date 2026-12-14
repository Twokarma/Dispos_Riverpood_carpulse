import 'package:app_cardibascular/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/cuenta_notifier.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/panel_pantalla.dart';
import '../widgets/skeleton.dart';

class CuentaPage extends ConsumerStatefulWidget {
  const CuentaPage({super.key});

  @override
  ConsumerState<CuentaPage> createState() => _CuentaPageState();
}

class _CuentaPageState extends ConsumerState<CuentaPage> {
  static const _nombres = {
    'sincronizacion': 'Guardar mi historial en el servidor',
    'compartir_reporte': 'Compartir reportes con mi médico',
    'gemini': 'Consejos personalizados con IA',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cuentaProvider.notifier).cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(cuentaProvider);
    final notifier = ref.read(cuentaProvider.notifier);

    return PanelPantalla(
      titulo: 'Mi cuenta',
      subtitulo: 'Tus datos, permisos y control de la información:',
      onRefresh: notifier.cargar,
      children: [
        if (st.cargando && st.creadaEn == null)
          const SkeletonTarjeta(height: 90, sobreSalvia: true)
        else
          TarjetaPanel(
            titulo: 'Cuenta',
            icono: Icons.verified_user_outlined,
            hijo: Text(
              st.creadaEn == null
                  ? 'Sin datos de creación'
                  : 'Creada el ${Fmt.fechaLarga(st.creadaEn!)}',
              style: const TextStyle(fontSize: 14, color: AppColors.carbon),
            ),
          ),
        TarjetaPanel(
          titulo: 'Permisos',
          icono: Icons.tune,
          hijo: Column(children: [
            for (final tipo in _nombres.keys)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(
                    child: Text(_nombres[tipo]!,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.carbon)),
                  ),
                  if (notifier.vigente(tipo))
                    TextButton(
                      onPressed: () => notifier.revocar(tipo),
                      child: const Text('Revocar'),
                    )
                  else
                    Text('No activo',
                        style: TextStyle(color: AppColors.carbon.withValues(alpha: 0.55))),
                ]),
              ),
            const SizedBox(height: 4),
            const NotaPanel(
                'Puedes revocar un permiso cuando quieras. Para volver a activarlo, la app te lo pedirá '
                'cuando lo necesite.'),
          ]),
        ),
        TarjetaPanel(
          titulo: 'Mis datos',
          icono: Icons.download_outlined,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const NotaPanel(
                'Copia toda tu información (perfiles, consultas, chequeos y factores) en formato JSON. '
                'No incluye los enlaces de reportes compartidos.'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: st.exportando ? null : notifier.exportar,
                icon: const Icon(Icons.copy_all),
                label: Text(st.exportando ? 'Exportando...' : 'Exportar mis datos'),
              ),
            ),
          ]),
        ),
        TarjetaPanel(
          titulo: 'Eliminar cuenta',
          icono: Icons.delete_outline,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const NotaPanel(
                'Borra tu cuenta y todos tus datos del servidor. Es inmediato y no se puede deshacer.'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.elevado,
                  side: const BorderSide(color: AppColors.elevado),
                  minimumSize: const Size(64, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  final eliminada = await notifier.borrarCuenta();
                  if (eliminada) nav.pushNamedAndRemoveUntil(Routes.login, (_) => false);
                },
                child: const Text('Eliminar mi cuenta'),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}


