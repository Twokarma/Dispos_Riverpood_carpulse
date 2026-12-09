import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../application/controllers/reportes_controller.dart';
//import '../models/reporte_model.dart';
import '../data/models/reporte_model.dart';
import 'theme/app_theme.dart';
import 'widgets/panel_pantalla.dart';
import 'widgets/skeleton.dart';

class ReportesPage extends GetView<ReportesController> {
  const ReportesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PanelPantalla(
      titulo: 'Para mi médico',
      subtitulo: 'Enlaces temporales para que tu médico vea tu reporte:',
      onRefresh: controller.cargar,
      boton: Obx(() => SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: controller.creando.value ? null : controller.crear,
              icon: controller.creando.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.negro))
                  : const Icon(Icons.share_outlined),
              label: Text(controller.creando.value ? 'Creando...' : 'Crear enlace'),
            ),
          )),
      children: [
        TarjetaPanel(
          titulo: 'Vigencia del enlace',
          icono: Icons.timer_outlined,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Obx(() => Wrap(spacing: 8, children: [
                  for (final d in ReportesController.diasDisponibles)
                    ChoiceChip(
                      label: Text('$d días'),
                      selected: controller.dias.value == d,
                      selectedColor: AppColors.amarillo,
                      backgroundColor: AppColors.campo,
                      showCheckmark: false,
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.negro),
                      onSelected: (_) => controller.elegirDias(d),
                    ),
                ])),
            const SizedBox(height: 10),
            const NotaPanel(
                'El enlace caduca solo. Puedes revocarlo antes desde la lista. Tu médico no necesita cuenta.'),
          ]),
        ),
        Obx(() {
          if (controller.cargando.value && controller.reportes.isEmpty) {
            return const SkeletonLista(items: 3, sobreSalvia: true);
          }
          if (controller.reportes.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text('No tienes enlaces activos.',
                    style: TextStyle(color: AppColors.negro.withOpacity(0.7))),
              ),
            );
          }
          return Column(children: [
            for (final r in controller.reportes) _TarjetaReporte(reporte: r),
          ]);
        }),
      ],
    );
  }
}

class _TarjetaReporte extends StatelessWidget {
  final ReporteModel reporte;
  const _TarjetaReporte({required this.reporte});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ReportesController>();
    final f = reporte.expiraEn;
    final texto = 'Vence el ${f.day}/${f.month.toString().padLeft(2, '0')}/${f.year}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
      decoration:
          BoxDecoration(color: AppColors.tarjetaPanel, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.description_outlined,
              color: reporte.vigente ? AppColors.amarillo : Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(reporte.vigente ? 'Enlace activo' : 'Enlace vencido',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.negro)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(texto, style: TextStyle(fontSize: 12, color: AppColors.negro.withOpacity(0.65))),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => c.verAccesos(reporte), child: const Text('Ver accesos')),
          TextButton(
            onPressed: () => c.revocar(reporte),
            style: TextButton.styleFrom(foregroundColor: AppColors.elevado),
            child: const Text('Revocar'),
          ),
        ]),
      ]),
    );
  }
}
