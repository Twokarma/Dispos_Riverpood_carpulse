import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../application/controllers/cuenta_controller.dart';
import '../../core/constants/app_theme.dart';
import '../widgets/panel_pantalla.dart';
import '../widgets/skeleton.dart';

class CuentaPage extends GetView<CuentaController> {
  const CuentaPage({super.key});

  static const _nombres = {
    'sincronizacion': 'Guardar mi historial en el servidor',
    'compartir_reporte': 'Compartir reportes con mi médico',
    'gemini': 'Consejos personalizados con IA',
  };

  @override
  Widget build(BuildContext context) {
    return PanelPantalla(
      titulo: 'Mi cuenta',
      subtitulo: 'Tus datos, permisos y control de la información:',
      onRefresh: controller.cargar,
      children: [
        Obx(() {
          if (controller.cargando.value && controller.creadaEn.value == null) {
            return const SkeletonTarjeta(height: 90, sobreSalvia: true);
          }
          final f = controller.creadaEn.value;
          return TarjetaPanel(
            titulo: 'Cuenta',
            icono: Icons.verified_user_outlined,
            hijo: Text(
              f == null ? 'Sin datos de creación' : 'Creada el ${Fmt.fechaLarga(f)}',
              style: const TextStyle(fontSize: 14, color: AppColors.carbon),
            ),
          );
        }),
        TarjetaPanel(
          titulo: 'Permisos',
          icono: Icons.tune,
          hijo: Obx(() => Column(children: [
                for (final tipo in _nombres.keys)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      Expanded(
                        child: Text(_nombres[tipo]!,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.carbon)),
                      ),
                      if (controller.vigente(tipo))
                        TextButton(
                          onPressed: () => controller.revocar(tipo),
                          child: const Text('Revocar'),
                        )
                      else
                        Text('No activo',
                            style: TextStyle(color: AppColors.carbon.withOpacity(0.55))),
                    ]),
                  ),
                const SizedBox(height: 4),
                const NotaPanel(
                    'Puedes revocar un permiso cuando quieras. Para volver a activarlo, la app te lo pedirá '
                    'cuando lo necesite.'),
              ])),
        ),
        TarjetaPanel(
          titulo: 'Mis datos',
          icono: Icons.download_outlined,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const NotaPanel(
                'Copia toda tu información (perfiles, consultas, chequeos y factores) en formato JSON. '
                'No incluye los enlaces de reportes compartidos.'),
            const SizedBox(height: 12),
            Obx(() => SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: controller.exportando.value ? null : controller.exportar,
                    icon: const Icon(Icons.copy_all),
                    label: Text(controller.exportando.value ? 'Exportando...' : 'Exportar mis datos'),
                  ),
                )),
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
                onPressed: controller.borrarCuenta,
                child: const Text('Eliminar mi cuenta'),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}
