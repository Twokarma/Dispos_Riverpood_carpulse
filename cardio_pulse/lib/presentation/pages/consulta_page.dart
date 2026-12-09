import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../application/controllers/consulta_controller.dart';
import '../../core/constants/app_theme.dart';
import '../widgets/campo_combo.dart';
import '../widgets/panel_pantalla.dart';

/// Preparar la consulta: registrar la visita, ver preguntas para el médico y recomendaciones.
class ConsultaPage extends GetView<ConsultaController> {
  const ConsultaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PanelPantalla(
      titulo: 'Mi consulta',
      subtitulo: 'Registra tu visita y prepárala con tus datos:',
      onRefresh: controller.cargarGuia,
      children: [
        TarjetaPanel(
          titulo: 'Registrar consulta',
          icono: Icons.event_available_outlined,
          // Los campos van sobre tarjeta crema: se usa el tema claro para que el texto se lea.
          hijo: Theme(
            data: AppTheme.claro(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Obx(() {
              final f = controller.fecha.value;
              return OutlinedButton.icon(
                onPressed: () => controller.elegirFecha(context),
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(f == null ? 'Elegir fecha' : Fmt.fechaLarga(f)),
              );
            }),
            const SizedBox(height: 12),
            CampoCombo(
              controller: controller.profesional,
              opciones: ConsultaController.doctores,
              etiqueta: 'Profesional (opcional)',
              icono: Icons.person_outline,
            ),
            const SizedBox(height: 10),
            CampoCombo(
              controller: controller.motivo,
              opciones: ConsultaController.motivos,
              etiqueta: 'Motivo (opcional)',
              icono: Icons.notes,
              maxCaracteres: 300,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller.notas,
              maxLines: 3,
              maxLength: 2000,
              decoration: AppTheme.campo(label: 'Notas (opcional)', icono: Icons.edit_note),
            ),
            const SizedBox(height: 12),
            Obx(() => SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: controller.guardando.value ? null : controller.guardar,
                    child: Text(controller.guardando.value ? 'Guardando...' : 'Guardar consulta'),
                  ),
                )),
          ]),
          ),
        ),
        TarjetaPanel(
          titulo: 'Preguntas para tu médico',
          icono: Icons.help_outline,
          hijo: Obx(() {
            if (controller.cargandoGuia.value && controller.preguntas.isEmpty) {
              return const Center(
                  child: CircularProgressIndicator(color: AppColors.naranja, strokeWidth: 2.2));
            }
            if (controller.preguntas.isEmpty) {
              return const NotaPanel(
                  'Aún no hay preguntas. Registra un chequeo para generar la guía.');
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final p in controller.preguntas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('• $p',
                      style: const TextStyle(fontSize: 14, height: 1.35, color: AppColors.carbon)),
                ),
              if (controller.avisoGuia.value.isNotEmpty) ...[
                const SizedBox(height: 4),
                NotaPanel(controller.avisoGuia.value),
              ],
            ]);
          }),
        ),
        TarjetaPanel(
          titulo: 'Recomendaciones',
          icono: Icons.lightbulb_outline,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const NotaPanel(
                'Consejos según tus factores de riesgo. Se generan con IA solo si lo permites; si no, '
                'usamos reglas fijas. No se guardan.'),
            const SizedBox(height: 12),
            Obx(() => SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed:
                        controller.cargandoConsejos.value ? null : controller.recomendar,
                    icon: controller.cargandoConsejos.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2))
                        : const Icon(Icons.auto_awesome_outlined),
                    label: Text(controller.cargandoConsejos.value
                        ? 'Generando...'
                        : 'Generar recomendaciones'),
                  ),
                )),
            Obx(() {
              if (controller.consejos.isEmpty) return const SizedBox.shrink();
              final fuente = controller.fuenteConsejos.value == 'gemini'
                  ? 'Generadas con IA'
                  : 'Según reglas fijas';
              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  NotaPanel(fuente),
                  const SizedBox(height: 8),
                  for (final c in controller.consejos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text('${c.area}: ${c.texto}',
                          style: const TextStyle(
                              fontSize: 14, height: 1.35, color: AppColors.carbon)),
                    ),
                ]),
              );
            }),
          ]),
        ),
      ],
    );
  }
}