import '../../domain/repositories/registro_repository.dart';
import '../models/registro_model.dart';
import '../models/reporte_model.dart';
import '../services/api_service.dart';

Map<String, dynamic> _mapa(dynamic x) => Map<String, dynamic>.from(x as Map);

/// Todas las llamadas a la API CardioPulse (contrato v0.4.0).
class RegistroRepositoryImpl implements RegistroRepository {
  RegistroRepositoryImpl(this._api);
  final ApiService _api;

  // ---- cuenta / perfil
  @override
  Future<Map<String, dynamic>> pull() async => _mapa(await _api.get('/v1/sync/pull'));

  @override
  Future<Map<String, dynamic>> me() async => _mapa(await _api.get('/v1/me'));

  @override
  Future<void> borrarCuenta() => _api.delete('/v1/me');

  @override
  Future<Map<String, dynamic>> exportar() async => _mapa(await _api.get('/v1/export'));

  @override
  Future<Map<String, dynamic>> crearPerfil({
    String? alias,
    required String fechaNacimiento, // yyyy-MM-dd
    required int sexo, // 1 hombre, 0 mujer
  }) async =>
      _mapa(await _api.post('/v1/perfiles', {
        'alias': alias,
        'fecha_nacimiento': fechaNacimiento,
        'sexo': sexo,
      }));

  // ---- consentimientos
  @override
  Future<Map<String, dynamic>> consentimientos() async =>
      _mapa(await _api.get('/v1/consentimientos'));

  @override
  Future<void> decidirConsentimiento(String tipo, bool aceptado, {String version = '1.0'}) =>
      _api.post('/v1/consentimientos', {'tipo': tipo, 'version': version, 'aceptado': aceptado});

  // ---- registro de consultas y evaluaciones
  @override
  Future<Map<String, dynamic>> crearConsulta({
    required String perfilId,
    required String fecha, // yyyy-MM-dd
    String? profesional,
    String? motivo,
    String? notas,
  }) async =>
      _mapa(await _api.post('/v1/consultas', {
        'perfil_id': perfilId,
        'fecha': fecha,
        'profesional': profesional,
        'motivo': motivo,
        'notas': notas,
      }));

  @override
  Future<RegistroModel> evaluar(Map<String, dynamic> chequeo, String perfilId) async =>
      RegistroModel.fromJson(
          _mapa(await _api.post('/v1/evaluaciones', {...chequeo, 'perfil_id': perfilId})));

  @override
  Future<List<RegistroModel>> historial(String perfilId) async {
    final r = await _api.get('/v1/historial', query: {'perfil_id': perfilId});
    return (r as List).map((e) => RegistroModel.fromJson(_mapa(e))).toList();
  }

  // ---- historial comparado y gráficas
  @override
  Future<Map<String, dynamic>> comparar(String idA, String idB) async =>
      _mapa(await _api.get('/v1/historial/comparar', query: {'a': idA, 'b': idB}));

  @override
  Future<Map<String, dynamic>> variables(
    String perfilId,
    List<String> nombres, {
    DateTime? desde,
  }) async =>
      _mapa(await _api.get('/v1/graficas/variables', query: {
        'perfil_id': perfilId,
        'variables': nombres.join(','),
        if (desde != null) 'desde': desde.toUtc().toIso8601String(),
      }));

  @override
  Future<List<double>> riesgo(String perfilId, {DateTime? desde}) async {
    final r = await _api.get('/v1/graficas/riesgo', query: {
      'perfil_id': perfilId,
      if (desde != null) 'desde': desde.toUtc().toIso8601String(),
    });
    return (r as List).map<double>((e) {
      final v = e is Map ? (e['probabilidad'] ?? e['riesgo'] ?? e['valor'] ?? 0) : e;
      return (v as num).toDouble();
    }).toList();
  }

  @override
  Future<Map<String, int>> distribucion(String perfilId, {DateTime? desde}) async {
    final r = _mapa(await _api.get('/v1/graficas/distribucion', query: {
      'perfil_id': perfilId,
      if (desde != null) 'desde': desde.toUtc().toIso8601String(),
    }));
    final raw = r['distribucion'] is Map ? _mapa(r['distribucion']) : r;
    return {
      for (final e in raw.entries)
        if (e.value is num) e.key: (e.value as num).toInt()
    };
  }

  // ---- consulta: guía de preguntas y recomendaciones por perfil
  @override
  Future<Map<String, dynamic>> guia(String perfilId) async =>
      _mapa(await _api.get('/v1/perfiles/$perfilId/guia'));

  /// Gemini si hay consentimiento y clave; si no, reglas locales. No se guarda nada.
  @override
  Future<Map<String, dynamic>> recomendaciones(String perfilId) async =>
      _mapa(await _api.post('/v1/perfiles/$perfilId/recomendaciones', null));

  // ---- consejos sueltos a partir de factores (usado por el resultado)
  @override
  Future<List<ConsejoModel>> consejos(List<FactorModel> factores) async {
    final r = _mapa(await _api.post(
        '/v1/advice', {'factores': factores.map((f) => f.paraConsejos()).toList()}));
    return ((r['items'] as List?) ?? [])
        .map((e) => ConsejoModel('${e['area']}', '${e['texto']}'))
        .toList();
  }

  // ---- reportes para el médico
  @override
  Future<ReporteCreado> crearReporte(String perfilId, {int dias = 7}) async =>
      ReporteCreado.fromJson(
          _mapa(await _api.post('/v1/reportes', {'perfil_id': perfilId, 'dias': dias})));

  @override
  Future<List<ReporteModel>> reportes() async {
    final r = await _api.get('/v1/reportes');
    return (r as List).map((e) => ReporteModel.fromJson(_mapa(e))).toList();
  }

  @override
  Future<void> revocarReporte(String reporteId) => _api.delete('/v1/reportes/$reporteId');

  @override
  Future<AccesosReporte> accesosReporte(String reporteId) async =>
      AccesosReporte.fromJson(_mapa(await _api.get('/v1/reportes/$reporteId/accesos')));
}

