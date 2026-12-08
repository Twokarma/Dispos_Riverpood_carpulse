import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/datasources/api_service.dart';

/// Perfil activo (solo en memoria) y manejo del 403 de consentimiento.
class SesionController extends GetxController {
  final _repo = Get.find<RegistroRepository>();

  final perfilId = RxnString();
  final alias = ''.obs;
  final nacimiento = Rxn<DateTime>();
  final sexo = RxnInt(); // 1 hombre, 0 mujer

  /// Edad calculada desde la fecha de nacimiento.
  int? get edad {
    final n = nacimiento.value;
    if (n == null) return null;
    final h = DateTime.now();
    var e = h.year - n.year;
    if (h.month < n.month || (h.month == n.month && h.day < n.day)) e--;
    return e;
  }

  String get sexoTexto => sexo.value == 1 ? 'Hombre' : (sexo.value == 0 ? 'Mujer' : '');

  void limpiar() {
    perfilId.value = null;
    alias.value = '';
    nacimiento.value = null;
    sexo.value = null;
  }

  /// true = ya hay perfil, false = hay que crearlo, null = error (sin conexión, etc.).
  Future<bool?> iniciar() async {
    final r = await conConsentimiento(() => _repo.pull());
    if (r == null) return null;
    final lista = ((r['perfiles'] as List?) ?? [])
        .where((p) => p is Map && p['eliminado'] != true)
        .toList();
    if (lista.isEmpty) return false;
    final p = Map<String, dynamic>.from(lista.first as Map);
    perfilId.value = '${p['id']}';
    alias.value = '${p['alias'] ?? ''}';
    nacimiento.value = DateTime.tryParse('${p['fecha_nacimiento']}');
    final s = p['sexo'];
    sexo.value = s is num ? s.toInt() : null;
    return true;
  }

  Future<bool> crearPerfil(String nombre, DateTime nac, int sexoValor) async {
    String dos(int n) => n.toString().padLeft(2, '0');
    final r = await conConsentimiento(() => _repo.crearPerfil(
          alias: nombre,
          fechaNacimiento: '${nac.year}-${dos(nac.month)}-${dos(nac.day)}',
          sexo: sexoValor,
        ));
    if (r?['id'] == null) return false;
    perfilId.value = '${r!['id']}';
    alias.value = nombre;
    nacimiento.value = nac;
    sexo.value = sexoValor;
    return true;
  }

  /// Textos del diálogo de consentimiento según el tipo que pide la API.
  static const _textosConsentimiento = {
    'sincronizacion': (
      'Sincronizar tus datos',
      'Para guardar tu historial y usarlo desde varios dispositivos, tus datos de salud '
          'se guardan en el servidor, ligados a tu cuenta. Puedes revocarlo cuando quieras.',
    ),
    'compartir_reporte': (
      'Compartir un reporte',
      'Para crear un enlace que tu médico pueda abrir, el reporte sale del servidor '
          'mientras el enlace esté vigente. Caduca solo y puedes revocarlo cuando quieras.',
    ),
    'gemini': (
      'Recomendaciones con IA',
      'Para generar consejos personalizados, enviamos a Google Gemini tus factores de riesgo '
          'principales, sin valores exactos ni tu nombre. Puedes revocarlo cuando quieras.',
    ),
  };

  /// Ejecuta [accion]; si la API responde 403 pide el consentimiento [tipo] y reintenta una vez.
  Future<T?> conConsentimiento<T>(
    Future<T> Function() accion, {
    String tipo = 'sincronizacion',
  }) async {
    try {
      return await accion();
    } on DioException catch (e) {
      if (e.response?.statusCode != 403) {
        Get.snackbar('Error', ApiService.mensaje(e));
        return null;
      }
      final textos = _textosConsentimiento[tipo] ?? _textosConsentimiento['sincronizacion']!;
      final acepta = await Get.dialog<bool>(AlertDialog(
        title: Text(textos.$1),
        content: Text(textos.$2),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('No')),
          ElevatedButton(onPressed: () => Get.back(result: true), child: const Text('Acepto')),
        ],
      ));
      if (acepta != true) return null;
      try {
        await _repo.decidirConsentimiento(tipo, true);
        return await accion();
      } catch (e2) {
        Get.snackbar('Error', ApiService.mensaje(e2));
        return null;
      }
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
      return null;
    }
  }
}
