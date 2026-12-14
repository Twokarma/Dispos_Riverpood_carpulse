import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/router/app_router.dart';
import '../../data/services/api_service.dart';
import '../../domain/repositories/registro_repository.dart';
import '../providers/registro_provider.dart';
import 'registro_notifier.dart';

class CuentaState {
  const CuentaState({
    this.cargando = false,
    this.creadaEn,
    this.consentimientos = const {},
    this.exportando = false,
  });

  final bool cargando;
  final DateTime? creadaEn;
  final Map<String, Map<String, dynamic>> consentimientos;
  final bool exportando;

  CuentaState copyWith({
    bool? cargando,
    DateTime? creadaEn,
    Map<String, Map<String, dynamic>>? consentimientos,
    bool? exportando,
  }) =>
      CuentaState(
        cargando: cargando ?? this.cargando,
        creadaEn: creadaEn ?? this.creadaEn,
        consentimientos: consentimientos ?? this.consentimientos,
        exportando: exportando ?? this.exportando,
      );
}

/// Cuenta: datos, consentimientos, exportación y borrado.
class CuentaNotifier extends Notifier<CuentaState> {
  @override
  CuentaState build() => const CuentaState();

  RegistroRepository get _repo => ref.read(registroRepositoryProvider);
  RegistroNotifier get _registro => ref.read(registroProvider.notifier);

  bool vigente(String tipo) => state.consentimientos[tipo]?['vigente'] == true;

  Future<void> cargar() async {
    state = state.copyWith(cargando: true);
    try {
      final me = await _repo.me();
      final c = await _repo.consentimientos();
      if (!ref.mounted) return;
      state = state.copyWith(
        creadaEn: DateTime.tryParse('${me['creado_en']}')?.toLocal(),
        consentimientos: {
          for (final e in c.entries)
            if (e.value is Map) e.key: Map<String, dynamic>.from(e.value as Map)
        },
      );
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
    }
    if (ref.mounted) state = state.copyWith(cargando: false);
  }

  /// Copia al portapapeles todos los datos del usuario en JSON (sin tokens de reportes).
  Future<void> exportar() async {
    state = state.copyWith(exportando: true);
    try {
      final datos = await _repo.exportar();
      await Clipboard.setData(
          ClipboardData(text: const JsonEncoder.withIndent('  ').convert(datos)));
      avisar('Datos exportados', 'Copiamos tu información en formato JSON');
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
    }
    if (ref.mounted) state = state.copyWith(exportando: false);
  }

  /// Borra la cuenta en el servidor. true si se borró y la sesión quedó cerrada.
  Future<bool> borrarCuenta() async {
    final confirma = await mostrarDialogo<bool>((c) => AlertDialog(
          title: const Text('Eliminar tu cuenta'),
          content: const Text(
              'Se borran tu cuenta, tus perfiles, consultas, chequeos y reportes compartidos. '
              'No se puede deshacer.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Eliminar'),
            ),
          ],
        ));
    if (confirma != true) return false;
    try {
      await _repo.borrarCuenta();
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
      return false;
    }
    await _registro.cerrarSesion();
    return true;
  }

  /// Revoca un consentimiento (se guarda como una fila nueva).
  Future<void> revocar(String tipo) async {
    final ok = await _registro.conConsentimiento(() async {
      await _repo.decidirConsentimiento(tipo, false);
      return true;
    });
    if (ok == true) await cargar();
  }
}

final cuentaProvider =
    NotifierProvider.autoDispose<CuentaNotifier, CuentaState>(CuentaNotifier.new);

