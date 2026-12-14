import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/consulta_notifier.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/campo_combo.dart';
import '../widgets/panel_pantalla.dart';

/// Preparar la consulta: registrar la visita, ver preguntas para el médico y recomendaciones.
class ConsultaPage extends ConsumerStatefulWidget {
  const ConsultaPage({super.key});

  @override
  ConsumerState<ConsultaPage> createState() => _ConsultaPageState();
}

class _ConsultaPageState extends ConsumerState<ConsultaPage> {
  final _profesional = TextEditingController();
  final _motivo = TextEditingController();
  final _notas = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(consultaProvider.notifier).cargarGuia();
    });
  }

  @override
  void dispose() {
    _profesional.dispose();
    _motivo.dispose();
    _notas.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final notifier = ref.read(consultaProvider.notifier);
    final elegida = await showDatePicker(
      context: context,
      initialDate: ref.read(consultaProvider).fecha,
      firstDate: DateTime(hoy.year - 10),
      lastDate: hoy,
    );
    if (elegida != null) notifier.setFecha(elegida);
  }

  Future<void> _guardar() async {
    final ok = await ref.read(consultaProvider.notifier).guardar(
          profesional: _profesional.text,
          motivo: _motivo.text,
          notas: _notas.text,
        );
    if (ok && mounted) {
      _profesional.clear();
      _motivo.clear();
      _notas.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(consultaProvider);
    final notifier = ref.read(consultaProvider.notifier);

    return PanelPantalla(
      titulo: 'Mi consulta',
      subtitulo: 'Registra tu visita y prepárala con tus datos:',
      onRefresh: notifier.cargarGuia,
      children: [
        TarjetaPanel(
          titulo: 'Registrar consulta',
          icono: Icons.event_available_outlined,
          // Los campos van sobre tarjeta crema: se usa el tema claro para que el texto se lea.
          hijo: Theme(
            data: AppTheme.claro(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              OutlinedButton.icon(
                onPressed: _elegirFecha,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(Fmt.fechaLarga(st.fecha)),
              ),
              const SizedBox(height: 12),
              CampoCombo(
                controller: _profesional,
                opciones: ConsultaNotifier.doctores,
                etiqueta: 'Profesional (opcional)',
                icono: Icons.person_outline,
              ),
              const SizedBox(height: 10),
              CampoCombo(
                controller: _motivo,
                opciones: ConsultaNotifier.motivos,
                etiqueta: 'Motivo (opcional)',
                icono: Icons.notes,
                maxCaracteres: 300,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notas,
                maxLines: 3,
                maxLength: 2000,
                decoration: AppTheme.campo(label: 'Notas (opcional)', icono: Icons.edit_note),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: st.guardando ? null : _guardar,
                  child: Text(st.guardando ? 'Guardando...' : 'Guardar consulta'),
                ),
              ),
            ]),
          ),
        ),
        TarjetaPanel(
          titulo: 'Preguntas para tu médico',
          icono: Icons.help_outline,
          hijo: () {
            if (st.cargandoGuia && st.preguntas.isEmpty) {
              return const Center(
                  child: CircularProgressIndicator(color: AppColors.naranja, strokeWidth: 2.2));
            }
            if (st.preguntas.isEmpty) {
              return const NotaPanel(
                  'Aún no hay preguntas. Registra un chequeo para generar la guía.');
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final p in st.preguntas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('• $p',
                      style: const TextStyle(fontSize: 14, height: 1.35, color: AppColors.carbon)),
                ),
              if (st.avisoGuia.isNotEmpty) ...[
                const SizedBox(height: 4),
                NotaPanel(st.avisoGuia),
              ],
            ]);
          }(),
        ),
        TarjetaPanel(
          titulo: 'Recomendaciones',
          icono: Icons.lightbulb_outline,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const NotaPanel(
                'Consejos según tus factores de riesgo. Se generan con IA solo si lo permites; si no, '
                'usamos reglas fijas. No se guardan.'),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: st.cargandoConsejos ? null : notifier.recomendar,
                icon: st.cargandoConsejos
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.2))
                    : const Icon(Icons.auto_awesome_outlined),
                label: Text(st.cargandoConsejos ? 'Generando...' : 'Generar recomendaciones'),
              ),
            ),
            if (st.consejos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  NotaPanel(st.fuenteConsejos == 'gemini'
                      ? 'Generadas con IA'
                      : 'Según reglas fijas'),
                  const SizedBox(height: 8),
                  for (final c in st.consejos)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text('${c.area}: ${c.texto}',
                          style: const TextStyle(
                              fontSize: 14, height: 1.35, color: AppColors.carbon)),
                    ),
                ]),
              ),
          ]),
        ),
      ],
    );
  }
}

