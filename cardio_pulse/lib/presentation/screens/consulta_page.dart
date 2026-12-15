import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/consulta_notifier.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/campo_combo.dart';
import '../widgets/panel_pantalla.dart';

/// Reglas del formulario de consulta. Públicas para poder probarlas.
abstract final class ConsultaPageValidacion {
  // Límites de la API (api/app/schemas/registros.py → ConsultaCreate).
  static const maxProfesional = 200;
  static const maxMotivo = 300;
  static const maxNotas = 2000;

  static final _letra = RegExp(r'\p{L}', unicode: true);

  /// Motivo: obligatorio, con al menos 3 caracteres y alguna letra.
  static String? motivo(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Indica el motivo de la consulta';
    if (t.length < 3) return 'Escribe un motivo más descriptivo';
    if (!_letra.hasMatch(t)) return 'El motivo debe tener texto, no solo números o signos';
    if (t.length > maxMotivo) return 'Máximo $maxMotivo caracteres';
    return null;
  }

  /// Profesional: opcional; si se escribe, debe tener al menos 2 letras.
  static String? profesional(String v) {
    final t = v.trim();
    if (t.isEmpty) return null;
    if (_letra.allMatches(t).length < 2) return 'Escribe un nombre válido o déjalo vacío';
    if (t.length > maxProfesional) return 'Máximo $maxProfesional caracteres';
    return null;
  }
}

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
  final _focoMotivo = FocusNode();

  // Los errores se muestran cuando el usuario ya escribió en el campo o intentó
  // guardar, no apenas se abre la pantalla.
  bool _motivoTocado = false;
  bool _profesionalTocado = false;
  bool _intentoGuardar = false;

  // El listener también se dispara al mover el cursor: solo cuenta si cambió el texto.
  String _textoMotivo = '';
  String _textoProfesional = '';

  @override
  void initState() {
    super.initState();
    _motivo.addListener(_alCambiarMotivo);
    _profesional.addListener(_alCambiarProfesional);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(consultaProvider.notifier).cargarGuia();
    });
  }

  void _alCambiarMotivo() {
    if (!mounted || _motivo.text == _textoMotivo) return;
    _textoMotivo = _motivo.text;
    setState(() => _motivoTocado = true);
  }

  void _alCambiarProfesional() {
    if (!mounted || _profesional.text == _textoProfesional) return;
    _textoProfesional = _profesional.text;
    setState(() => _profesionalTocado = true);
  }

  @override
  void dispose() {
    _motivo.removeListener(_alCambiarMotivo);
    _profesional.removeListener(_alCambiarProfesional);
    _profesional.dispose();
    _motivo.dispose();
    _notas.dispose();
    _focoMotivo.dispose();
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
    final errorMotivo = ConsultaPageValidacion.motivo(_motivo.text);
    final errorProfesional = ConsultaPageValidacion.profesional(_profesional.text);
    if (errorMotivo != null || errorProfesional != null) {
      setState(() => _intentoGuardar = true);
      if (errorMotivo != null) _focoMotivo.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await ref.read(consultaProvider.notifier).guardar(
          profesional: _profesional.text,
          motivo: _motivo.text,
          notas: _notas.text,
        );
    if (ok && mounted) {
      _profesional.clear();
      _motivo.clear();
      _notas.clear();
      // Formulario limpio: no se muestran errores hasta que se vuelva a escribir.
      setState(() {
        _motivoTocado = false;
        _profesionalTocado = false;
        _intentoGuardar = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(consultaProvider);
    final notifier = ref.read(consultaProvider.notifier);
    final mostrarMotivo = _motivoTocado || _intentoGuardar;
    final mostrarProfesional = _profesionalTocado || _intentoGuardar;
    final errorMotivo = mostrarMotivo ? ConsultaPageValidacion.motivo(_motivo.text) : null;
    final errorProfesional =
        mostrarProfesional ? ConsultaPageValidacion.profesional(_profesional.text) : null;
    final listo = ConsultaPageValidacion.motivo(_motivo.text) == null &&
        ConsultaPageValidacion.profesional(_profesional.text) == null;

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
                controller: _motivo,
                focusNode: _focoMotivo,
                opciones: ConsultaNotifier.motivos,
                etiqueta: 'Motivo *',
                icono: Icons.notes,
                maxCaracteres: ConsultaPageValidacion.maxMotivo,
                errorText: errorMotivo,
              ),
              const SizedBox(height: 10),
              CampoCombo(
                controller: _profesional,
                opciones: ConsultaNotifier.doctores,
                etiqueta: 'Profesional (opcional)',
                icono: Icons.person_outline,
                maxCaracteres: ConsultaPageValidacion.maxProfesional,
                errorText: errorProfesional,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notas,
                maxLines: 3,
                maxLength: ConsultaPageValidacion.maxNotas,
                decoration: AppTheme.campo(label: 'Notas (opcional)', icono: Icons.edit_note),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  // Se puede tocar aunque falte algo: así se marcan los errores.
                  // Se ve atenuado hasta que el formulario es válido.
                  onPressed: st.guardando ? null : _guardar,
                  style: listo
                      ? null
                      : ElevatedButton.styleFrom(
                          backgroundColor: AppColors.carbon.withValues(alpha: 0.25),
                          foregroundColor: AppColors.carbon.withValues(alpha: 0.7),
                          elevation: 0,
                        ),
                  child: Text(st.guardando ? 'Guardando...' : 'Guardar consulta'),
                ),
              ),
              if (!listo && !st.guardando)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('* El motivo es obligatorio.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.carbon.withValues(alpha: 0.6))),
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

