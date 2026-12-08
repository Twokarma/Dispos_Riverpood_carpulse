import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/datasources/api_service.dart';
import 'home_controller.dart';
import 'sesion_controller.dart';

/// Cuenta: datos de la cuenta, consentimientos, exportación y borrado.
class CuentaController extends GetxController {
  final _repo = Get.find<RegistroRepository>();

  final cargando = false.obs;
  final creadaEn = Rxn<DateTime>();
  final consentimientos = <String, Map<String, dynamic>>{}.obs;
  final exportando = false.obs;

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    cargando.value = true;
    try {
      final me = await _repo.me();
      creadaEn.value = DateTime.tryParse('${me['creado_en']}')?.toLocal();
      final c = await _repo.consentimientos();
      consentimientos.assignAll({
        for (final e in c.entries)
          if (e.value is Map) e.key: Map<String, dynamic>.from(e.value as Map)
      });
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
    }
    cargando.value = false;
  }

  /// Copia al portapapeles todos los datos del usuario en JSON (sin tokens de reportes).
  Future<void> exportar() async {
    exportando.value = true;
    try {
      final datos = await _repo.exportar();
      final texto = const JsonEncoder.withIndent('  ').convert(datos);
      await Clipboard.setData(ClipboardData(text: texto));
      Get.snackbar('Datos exportados', 'Copiamos tu información en formato JSON');
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
    }
    exportando.value = false;
  }

  /// Borra la cuenta y todos sus datos en el servidor (inmediato, sin retención).
  Future<void> borrarCuenta() async {
    final confirma = await Get.dialog<bool>(AlertDialog(
      title: const Text('Eliminar tu cuenta'),
      content: const Text(
          'Se borran tu cuenta, tus perfiles, consultas, chequeos y reportes compartidos. '
          'No se puede deshacer.'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancelar')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
          onPressed: () => Get.back(result: true),
          child: const Text('Eliminar'),
        ),
      ],
    ));
    if (confirma != true) return;
    try {
      await _repo.borrarCuenta();
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
      return;
    }
    // Cierra sesión local y limpia el estado en memoria.
    await Get.find<HomeController>().cerrarSesion();
  }

  /// Dato de consentimiento para la pantalla: vigente o no.
  bool vigente(String tipo) => consentimientos[tipo]?['vigente'] == true;

  /// Revoca un consentimiento (se guarda como una fila nueva).
  Future<void> revocar(String tipo) async {
    // decidirConsentimiento devuelve void: se devuelve true explícitamente para saber si salió bien.
    final ok = await Get.find<SesionController>().conConsentimiento(() async {
      await _repo.decidirConsentimiento(tipo, false);
      return true;
    });
    if (ok == true) await cargar();
  }
}
