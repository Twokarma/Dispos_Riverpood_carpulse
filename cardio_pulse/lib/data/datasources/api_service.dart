import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'auth_service.dart';

/// Cliente HTTP único. Agrega el token de Google a cada petición.
class ApiService extends GetxService {
  final _auth = Get.find<AuthService>();
  late final Dio _dio;

  @override
  void onInit() {
    super.onInit();
    _dio = Dio(BaseOptions(
  baseUrl: dotenv.env['API_BASE_URL'] ?? 'http://localhost:8000',
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (o, h) async {
        final t = await _auth.idToken();
        if (t != null) o.headers['Authorization'] = 'Bearer $t';
        h.next(o);
      },
      onError: (e, h) async {
        // Token vencido: renueva y reintenta una sola vez.
        if (e.response?.statusCode == 401 && e.requestOptions.extra['retry'] != true) {
          final t = await _auth.idToken(forzar: true);
          if (t != null) {
            final r = e.requestOptions
              ..extra['retry'] = true
              ..headers['Authorization'] = 'Bearer $t';
            try {
              return h.resolve(await _dio.fetch(r));
            } catch (_) {}
          }
        }
        h.next(e);
      },
    ));
  }

  Future<dynamic> get(String ruta, {Map<String, dynamic>? query}) async =>
      (await _dio.get(ruta, queryParameters: query)).data;

  Future<dynamic> post(String ruta, Object? cuerpo) async =>
      (await _dio.post(ruta, data: cuerpo)).data;

  Future<dynamic> delete(String ruta) async => (await _dio.delete(ruta)).data;

  /// Mensaje legible desde un DioException (FastAPI manda {"detail": ...}).
  static String mensaje(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['detail'] != null) {
        final det = d['detail'];
        if (det is List) {
          return det
              .map((x) => x is Map ? '${(x['loc'] as List?)?.last}: ${x['msg']}' : '$x')
              .join('\n');
        }
        return det.toString();
      }
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        return 'No se pudo conectar con el servidor';
      }
      return 'Error ${e.response?.statusCode ?? ''}'.trim();
    }
    return 'Error inesperado';
  }
}
