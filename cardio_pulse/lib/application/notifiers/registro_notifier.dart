import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/router/app_router.dart';
import '../../data/models/registro_model.dart';
import '../../data/services/api_service.dart';
import '../../domain/repositories/registro_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/registro_provider.dart';

/// Perfil del usuario activo. Solo en memoria, nunca en el teléfono (ADR 0004).
class PerfilActivo {
  const PerfilActivo({required this.id, required this.alias, this.nacimiento, this.sexo});

  final String id;
  final String alias;
  final DateTime? nacimiento;
  final int? sexo; // 1 hombre, 0 mujer

  int? get edad {
    final n = nacimiento;
    if (n == null) return null;
    final h = DateTime.now();
    var e = h.year - n.year;
    if (h.month < n.month || (h.month == n.month && h.day < n.day)) e--;
    return e;
  }

  String get sexoTexto => sexo == 1 ? 'Hombre' : (sexo == 0 ? 'Mujer' : '');
}

class RegistroState {
  const RegistroState({
    this.perfil,
    this.registros = const [],
    this.ultimo,
    this.cargando = false,
  });

  final PerfilActivo? perfil;
  final List<RegistroModel> registros; // más reciente primero
  final RegistroModel? ultimo; // el que muestra la pantalla de resultado
  final bool cargando;

  RegistroModel? get reciente => registros.isEmpty ? null : registros.first;

  RegistroState copyWith({
    PerfilActivo? perfil,
    List<RegistroModel>? registros,
    RegistroModel? ultimo,
    bool? cargando,
  }) =>
      RegistroState(
        perfil: perfil ?? this.perfil,
        registros: registros ?? this.registros,
        ultimo: ultimo ?? this.ultimo,
        cargando: cargando ?? this.cargando,
      );
}

/// Textos del diálogo de consentimiento según el tipo que pide la API.
const _textosConsentimiento = {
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

/// Perfil, historial y evaluaciones. Reemplaza a SesionController y HomeController.
class RegistroNotifier extends Notifier<RegistroState> {
  @override
  RegistroState build() => const RegistroState();

  RegistroRepository get _repo => ref.read(registroRepositoryProvider);

  /// true = ya hay perfil, false = hay que crearlo, null = error (sin conexión, etc.).
  Future<bool?> cargarPerfil() async {
    final r = await conConsentimiento(() => _repo.pull());
    if (r == null) return null;
    final lista = ((r['perfiles'] as List?) ?? [])
        .where((p) => p is Map && p['eliminado'] != true)
        .toList();
    if (lista.isEmpty) return false;
    final p = Map<String, dynamic>.from(lista.first as Map);
    final s = p['sexo'];
    state = state.copyWith(
      perfil: PerfilActivo(
        id: '${p['id']}',
        alias: '${p['alias'] ?? ''}',
        nacimiento: DateTime.tryParse('${p['fecha_nacimiento']}'),
        sexo: s is num ? s.toInt() : null,
      ),
    );
    return true;
  }

  Future<bool> crearPerfil(String nombre, DateTime nac, int sexo) async {
    String dos(int n) => n.toString().padLeft(2, '0');
    final r = await conConsentimiento(() => _repo.crearPerfil(
          alias: nombre,
          fechaNacimiento: '${nac.year}-${dos(nac.month)}-${dos(nac.day)}',
          sexo: sexo,
        ));
    if (r?['id'] == null) return false;
    state = state.copyWith(
      perfil: PerfilActivo(id: '${r!['id']}', alias: nombre, nacimiento: nac, sexo: sexo),
    );
    return true;
  }

  Future<void> cargarHistorial() async {
    final id = state.perfil?.id;
    if (id == null) return;
    state = state.copyWith(cargando: true);
    final r = await conConsentimiento(() => _repo.historial(id));
    if (r != null) {
      r.sort((a, b) => b.fecha.compareTo(a.fecha));
      state = state.copyWith(registros: r);
    }
    state = state.copyWith(cargando: false);
  }

  Future<RegistroModel?> evaluar(Map<String, dynamic> datos) async {
    final id = state.perfil?.id;
    if (id == null) return null;
    state = state.copyWith(cargando: true);
    final r = await conConsentimiento(() => _repo.evaluar(datos, id));
    if (r != null) {
      await cargarHistorial();
      final reciente = state.reciente;
      state = state.copyWith(
        ultimo: (r.categoria.isNotEmpty || reciente == null) ? r : reciente,
      );
    }
    state = state.copyWith(cargando: false);
    return r;
  }

  /// Abre un chequeo del historial en la pantalla de resultado.
  void seleccionar(RegistroModel r) => state = state.copyWith(ultimo: r);

  /// Borra el perfil de memoria. Las pantallas deciden a dónde navegar.
  void limpiar() => state = const RegistroState();

  Future<void> cerrarSesion() async {
    await ref.read(authServiceProvider).logout();
    limpiar();
  }

  /// Cierra la sesión y abre el selector de cuentas. true si eligió una cuenta.
  Future<bool> cambiarCuenta() async {
    final auth = ref.read(authServiceProvider);
    await auth.logout();
    limpiar();
    try {
      return (await auth.signIn()) != null;
    } catch (_) {
      return false;
    }
  }

  /// Ejecuta [accion]; si la API responde 403 pide el consentimiento [tipo] y reintenta una vez.
  Future<T?> conConsentimiento<T>(
    Future<T> Function() accion, {
    String tipo = 'sincronizacion',
  }) async {
    try {
      return await accion();
    } on DioException catch (e) {
      if (e.response?.statusCode != 403) {
        avisar('Error', ApiService.mensaje(e));
        return null;
      }
      final acepta = await _pedirConsentimiento(tipo);
      if (acepta != true) return null;
      try {
        await _repo.decidirConsentimiento(tipo, true);
        return await accion();
      } catch (e2) {
        avisar('Error', ApiService.mensaje(e2));
        return null;
      }
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
      return null;
    }
  }

  Future<bool?> _pedirConsentimiento(String tipo) {
    final textos = _textosConsentimiento[tipo] ?? _textosConsentimiento['sincronizacion']!;
    return mostrarDialogo<bool>((c) => AlertDialog(
          title: Text(textos.$1),
          content: Text(textos.$2),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No')),
            ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Acepto')),
          ],
        ));
  }
}

final registroProvider =
    NotifierProvider<RegistroNotifier, RegistroState>(RegistroNotifier.new);

