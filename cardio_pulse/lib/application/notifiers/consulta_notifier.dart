import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/router/app_router.dart';
import '../../data/models/registro_model.dart';
import '../../domain/repositories/registro_repository.dart';
import '../providers/registro_provider.dart';
import 'registro_notifier.dart';

class ConsultaState {
  const ConsultaState({
    required this.fecha,
    this.guardando = false,
    this.preguntas = const [],
    this.avisoGuia = '',
    this.consejos = const [],
    this.fuenteConsejos = '',
    this.cargandoGuia = false,
    this.cargandoConsejos = false,
  });

  final DateTime fecha;
  final bool guardando;
  final List<String> preguntas;
  final String avisoGuia;
  final List<ConsejoModel> consejos;
  final String fuenteConsejos; // gemini | reglas
  final bool cargandoGuia;
  final bool cargandoConsejos;

  ConsultaState copyWith({
    DateTime? fecha,
    bool? guardando,
    List<String>? preguntas,
    String? avisoGuia,
    List<ConsejoModel>? consejos,
    String? fuenteConsejos,
    bool? cargandoGuia,
    bool? cargandoConsejos,
  }) =>
      ConsultaState(
        fecha: fecha ?? this.fecha,
        guardando: guardando ?? this.guardando,
        preguntas: preguntas ?? this.preguntas,
        avisoGuia: avisoGuia ?? this.avisoGuia,
        consejos: consejos ?? this.consejos,
        fuenteConsejos: fuenteConsejos ?? this.fuenteConsejos,
        cargandoGuia: cargandoGuia ?? this.cargandoGuia,
        cargandoConsejos: cargandoConsejos ?? this.cargandoConsejos,
      );
}

/// Preparar la consulta: registrar la visita, guía de preguntas y recomendaciones.
class ConsultaNotifier extends Notifier<ConsultaState> {
  // Opciones de los combos (cambia los nombres por tus doctores reales)
  static const doctores = [
    'Dra. Ana Pérez (Cardiología)',
    'Dr. Carlos Mamani (Cardiología)',
    'Dra. Lucía Rojas (Medicina interna)',
    'Dr. Jorge Quispe (Medicina general)',
  ];

  static const motivos = [
    'Control de rutina',
    'Control de presión arterial',
    'Dolor o molestia en el pecho',
    'Palpitaciones',
    'Falta de aire',
    'Mareos o desmayo',
    'Revisión de resultados',
  ];

  @override
  ConsultaState build() => ConsultaState(fecha: DateTime.now());

  RegistroRepository get _repo => ref.read(registroRepositoryProvider);
  RegistroNotifier get _registro => ref.read(registroProvider.notifier);

  void setFecha(DateTime f) => state = state.copyWith(fecha: f);

  Future<void> cargarGuia() async {
    final id = ref.read(registroProvider).perfil?.id;
    if (id == null) return;
    state = state.copyWith(cargandoGuia: true);
    final g = await _registro.conConsentimiento(() => _repo.guia(id));
    if (ref.mounted) {
      state = state.copyWith(
        preguntas: g == null
            ? state.preguntas
            : ((g['preguntas'] as List?) ?? []).map((e) => '$e').toList(),
        avisoGuia: g == null ? state.avisoGuia : '${g['aviso'] ?? ''}',
        cargandoGuia: false,
      );
    }
  }

  /// Pide consejos a Gemini (con consentimiento) o a las reglas locales si no hay clave.
  Future<void> recomendar() async {
    final id = ref.read(registroProvider).perfil?.id;
    if (id == null) return;
    state = state.copyWith(cargandoConsejos: true);
    final r = await _registro.conConsentimiento(
      () => _repo.recomendaciones(id),
      tipo: 'gemini',
    );
    if (ref.mounted) {
      state = state.copyWith(
        fuenteConsejos: r == null ? state.fuenteConsejos : '${r['fuente'] ?? ''}',
        consejos: r == null
            ? state.consejos
            : ((r['items'] as List?) ?? [])
                .map((e) => ConsejoModel('${e['area']}', '${e['texto']}'))
                .toList(),
        cargandoConsejos: false,
      );
    }
  }

  /// Registra la consulta en el servidor. Devuelve true si se guardó.
  Future<bool> guardar({
    required String profesional,
    required String motivo,
    required String notas,
  }) async {
    final id = ref.read(registroProvider).perfil?.id;
    final f = state.fecha;
    if (id == null) return false;
    // Defensa extra: la pantalla ya valida, pero nunca se envía sin motivo ni con fecha futura.
    if (motivo.trim().isEmpty) {
      avisar('Falta el motivo', 'Indica el motivo de la consulta');
      return false;
    }
    if (f.isAfter(DateTime.now())) {
      avisar('Fecha inválida', 'La consulta no puede tener una fecha futura');
      return false;
    }
    state = state.copyWith(guardando: true);
    final r = await _registro.conConsentimiento(() => _repo.crearConsulta(
          perfilId: id,
          fecha: _iso(f),
          profesional: _vacioANulo(profesional),
          motivo: _vacioANulo(motivo),
          notas: _vacioANulo(notas),
        ));
    if (ref.mounted) state = state.copyWith(guardando: false);
    if (r == null) return false;
    // No hay pantalla de historial de consultas: no prometerla en el mensaje.
    avisar('Consulta guardada', 'Quedó registrada en tu cuenta y aparece en los reportes para tu médico');
    return true;
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String? _vacioANulo(String s) => s.trim().isEmpty ? null : s.trim();
}

final consultaProvider =
    NotifierProvider.autoDispose<ConsultaNotifier, ConsultaState>(ConsultaNotifier.new);

