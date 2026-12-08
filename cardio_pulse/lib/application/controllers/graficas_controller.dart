import 'package:get/get.dart';
import 'package:printing/printing.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/datasources/pdf_service.dart';
import '../../data/models/comparacion_model.dart';
import 'home_controller.dart';
import 'sesion_controller.dart';

class GraficasController extends GetxController {
  final _repo = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();

  /// 0 = Semana, 1 = Mes, 2 = Año
  final periodo = 0.obs;
  static const _dias = [7, 30, 365];

  /// Variables clínicas que se grafican (nombres de la API).
  static const variablesGraficadas = ['chol', 'trestbps', 'thalach'];

  final serie = <double>[].obs; // probabilidades 0..1, de más antigua a más reciente
  final distribucion = <String, int>{}.obs;
  final variables = <String, List<double>>{}.obs; // nombre -> valores en orden cronológico
  final comparacion = Rxn<ComparacionModel>(); // último chequeo vs. el anterior
  final cargando = false.obs;
  final generandoPdf = false.obs;

  double get ultimo => serie.isEmpty ? 0 : serie.last;

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    final id = _sesion.perfilId.value;
    if (id == null) return;
    cargando.value = true;
    final desde = DateTime.now().subtract(Duration(days: _dias[periodo.value]));
    final r = await _sesion.conConsentimiento(() => _repo.riesgo(id, desde: desde));
    if (r != null) serie.assignAll(r.length > 8 ? r.sublist(r.length - 8) : r);
    final d = await _sesion.conConsentimiento(() => _repo.distribucion(id, desde: desde));
    if (d != null) distribucion.assignAll(d);
    final v = await _sesion.conConsentimiento(
        () => _repo.variables(id, variablesGraficadas, desde: desde));
    if (v != null) variables.assignAll(_valoresPorVariable(v));
    await _cargarComparacion();
    cargando.value = false;
  }

  /// Compara los dos chequeos más recientes (si hay al menos dos en el historial).
  Future<void> _cargarComparacion() async {
    final registros = Get.find<HomeController>().registros;
    if (registros.length < 2) {
      comparacion.value = null;
      return;
    }
    final r = await _sesion.conConsentimiento(
        () => _repo.comparar(registros[1].id, registros[0].id));
    comparacion.value = r == null ? null : ComparacionModel.fromJson(r);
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
    periodo.value = i;
    cargar();
  }

  /// Genera el PDF con todos los registros y abre el menú de compartir/guardar.
  Future<void> descargarPdf() async {
    final registros = Get.find<HomeController>().registros.toList();
    if (registros.isEmpty) {
      Get.snackbar('Sin registros', 'Aún no tienes chequeos para exportar');
      return;
    }
    generandoPdf.value = true;
    try {
      final bytes = await PdfService.generar(
        alias: _sesion.alias.value,
        edad: _sesion.edad,
        sexo: _sesion.sexoTexto,
        registros: registros,
      );
      await Printing.sharePdf(bytes: bytes, filename: 'cardiopulse_registros.pdf');
    } catch (_) {
      Get.snackbar('Error', 'No se pudo generar el PDF');
    } finally {
      generandoPdf.value = false;
    }
  }
}
