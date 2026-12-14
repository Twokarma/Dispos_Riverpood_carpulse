import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/router/app_router.dart';
import '../../data/models/comparacion_model.dart';
import '../../data/services/pdf_service.dart';
import '../../domain/repositories/registro_repository.dart';
import '../providers/registro_provider.dart';
import 'registro_notifier.dart';

class GraficasState {
  const GraficasState({
    this.periodo = 0,
    this.serie = const [],
    this.distribucion = const {},
    this.variables = const {},
    this.comparacion,
    this.cargando = false,
    this.generandoPdf = false,
  });

  /// 0 = Semana, 1 = Mes, 2 = Año
  final int periodo;
  final List<double> serie; // probabilidades 0..1, de más antigua a más reciente
  final Map<String, int> distribucion;
  final Map<String, List<double>> variables; // nombre -> valores en orden cronológico
  final ComparacionModel? comparacion; // último chequeo vs. el anterior
  final bool cargando;
  final bool generandoPdf;

  double get ultimo => serie.isEmpty ? 0 : serie.last;

  GraficasState copyWith({
    int? periodo,
    List<double>? serie,
    Map<String, int>? distribucion,
    Map<String, List<double>>? variables,
    ComparacionModel? comparacion,
    bool? cargando,
    bool? generandoPdf,
  }) =>
      GraficasState(
        periodo: periodo ?? this.periodo,
        serie: serie ?? this.serie,
        distribucion: distribucion ?? this.distribucion,
        variables: variables ?? this.variables,
        comparacion: comparacion ?? this.comparacion,
        cargando: cargando ?? this.cargando,
        generandoPdf: generandoPdf ?? this.generandoPdf,
      );
}

/// Gráficas de riesgo, distribución, comparación y reporte en PDF.
class GraficasNotifier extends Notifier<GraficasState> {
  static const _dias = [7, 30, 365];

  /// Variables clínicas que se grafican (nombres de la API).
  static const variablesGraficadas = ['chol', 'trestbps', 'thalach'];

  @override
  GraficasState build() => const GraficasState();

  RegistroRepository get _repo => ref.read(registroRepositoryProvider);

  Future<void> cargar() async {
    final id = ref.read(registroProvider).perfil?.id;
    if (id == null) return;
    state = state.copyWith(cargando: true);
    final reg = ref.read(registroProvider.notifier);
    final desde = DateTime.now().subtract(Duration(days: _dias[state.periodo]));
    final r = await reg.conConsentimiento(() => _repo.riesgo(id, desde: desde));
    final d = await reg.conConsentimiento(() => _repo.distribucion(id, desde: desde));
    final v = await reg.conConsentimiento(
        () => _repo.variables(id, variablesGraficadas, desde: desde));

    // Compara los dos chequeos más recientes (si hay al menos dos).
    final registros = ref.read(registroProvider).registros;
    ComparacionModel? comp;
    if (registros.length >= 2) {
      final c = await reg.conConsentimiento(
          () => _repo.comparar(registros[1].id, registros[0].id));
      comp = c == null ? null : ComparacionModel.fromJson(c);
    }
    if (!ref.mounted) return;
    state = GraficasState(
      periodo: state.periodo,
      serie: r == null ? state.serie : (r.length > 8 ? r.sublist(r.length - 8) : r),
      distribucion: d ?? state.distribucion,
      variables: v == null ? state.variables : _valoresPorVariable(v),
      comparacion: comp,
      cargando: false,
      generandoPdf: state.generandoPdf,
    );
  }

  /// Convierte {variable: [{fecha, valor}, ...]} en {variable: [valor, ...]}, ignorando nulos.
  static Map<String, List<double>> _valoresPorVariable(Map<String, dynamic> raw) {
    final salida = <String, List<double>>{};
    for (final e in raw.entries) {
      if (e.value is! List) continue;
      salida[e.key] = (e.value as List)
          .whereType<Map>()
          .map((p) => p['valor'])
          .whereType<num>()
          .map((n) => n.toDouble())
          .toList();
    }
    return salida;
  }

  void cambiarPeriodo(int i) {
    state = state.copyWith(periodo: i);
    cargar();
  }

  /// Genera el PDF con todos los registros y abre el menú de compartir/guardar.
  Future<void> descargarPdf() async {
    final st = ref.read(registroProvider);
    final registros = st.registros.toList();
    if (registros.isEmpty) {
      avisar('Sin registros', 'Aún no tienes chequeos para exportar');
      return;
    }
    state = state.copyWith(generandoPdf: true);
    try {
      final bytes = await PdfService.generar(
        alias: st.perfil?.alias ?? '',
        edad: st.perfil?.edad,
        sexo: st.perfil?.sexoTexto ?? '',
        registros: registros,
      );
      await Printing.sharePdf(bytes: bytes, filename: 'cardiopulse_registros.pdf');
    } catch (_) {
      avisar('Error', 'No se pudo generar el PDF');
    }
    if (ref.mounted) state = state.copyWith(generandoPdf: false);
  }
}

final graficasProvider =
    NotifierProvider.autoDispose<GraficasNotifier, GraficasState>(GraficasNotifier.new);

