import '../../data/models/registro_model.dart';
import '../../data/models/reporte_model.dart';

abstract class RegistroRepository {
  Future<Map<String, dynamic>> pull();
  Future<Map<String, dynamic>> me();
  Future<void> borrarCuenta();
  Future<Map<String, dynamic>> exportar();
  Future<Map<String, dynamic>> crearPerfil({
    String? alias,
    required String fechaNacimiento, // yyyy-MM-dd
    required int sexo, // 1 hombre, 0 mujer
  });
  Future<Map<String, dynamic>> consentimientos();
  Future<void> decidirConsentimiento(String tipo, bool aceptado, {String version = '1.0'});
  Future<Map<String, dynamic>> crearConsulta({
    required String perfilId,
    required String fecha, // yyyy-MM-dd
    String? profesional,
    String? motivo,
    String? notas,
  });
  Future<RegistroModel> evaluar(Map<String, dynamic> chequeo, String perfilId);
  Future<List<RegistroModel>> historial(String perfilId);
  Future<Map<String, dynamic>> comparar(String idA, String idB);
  Future<Map<String, dynamic>> variables(
    String perfilId,
    List<String> nombres, {
    DateTime? desde,
  });
  Future<List<double>> riesgo(String perfilId, {DateTime? desde});
  Future<Map<String, int>> distribucion(String perfilId, {DateTime? desde});
  Future<Map<String, dynamic>> guia(String perfilId);
  Future<Map<String, dynamic>> recomendaciones(String perfilId);
  Future<List<ConsejoModel>> consejos(List<FactorModel> factores);
  Future<ReporteCreado> crearReporte(String perfilId, {int dias = 7});
  Future<List<ReporteModel>> reportes();
  Future<void> revocarReporte(String reporteId);
  Future<AccesosReporte> accesosReporte(String reporteId);
}

