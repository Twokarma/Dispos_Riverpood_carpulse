import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/datasources/api_service.dart';
import '../../data/models/reporte_model.dart';
import 'sesion_controller.dart';

/// Reportes compartidos con el médico: crear enlace, listar, revocar y ver accesos.
class ReportesController extends GetxController {
  final _repo = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();

  static const diasDisponibles = [7, 15, 30];
  final dias = 7.obs;
  final reportes = <ReporteModel>[].obs;
  final cargando = false.obs;
  final creando = false.obs;

  @override
  void onInit() {
    super.onInit();
    cargar();
  }

  Future<void> cargar() async {
    cargando.value = true;
    try {
      reportes.assignAll(await _repo.reportes());
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
    }
    cargando.value = false;
  }

  void elegirDias(int d) => dias.value = d;

  /// Crea el enlace. El token solo se muestra y copia en este momento.
  Future<void> crear() async {
    final perfil = _sesion.perfilId.value;
    if (perfil == null) return;
    creando.value = true;
    final r = await _sesion.conConsentimiento(
      () => _repo.crearReporte(perfil, dias: dias.value),
      tipo: 'compartir_reporte',
    );
    creando.value = false;
    if (r == null) return;

    await Clipboard.setData(ClipboardData(text: r.token));
    await Get.dialog(AlertDialog(
      title: const Text('Enlace creado'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Este código solo se muestra esta vez. Ya se copió al portapapeles.'),
        const SizedBox(height: 12),
        SelectableText(r.token, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
        const SizedBox(height: 12),
        Text('Vence el ${_fecha(r.expiraEn)}.'),
      ]),
      actions: [TextButton(onPressed: () => Get.back(), child: const Text('Entendido'))],
    ));
    await cargar();
  }

  Future<void> revocar(ReporteModel rep) async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: const Text('Revocar enlace'),
      content: const Text('Tu médico ya no podrá abrir este reporte.'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () => Get.back(result: true), child: const Text('Revocar')),
      ],
    ));
    if (ok != true) return;
    try {
      await _repo.revocarReporte(rep.id);
      reportes.remove(rep);
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
    }
  }

  Future<void> verAccesos(ReporteModel rep) async {
    try {
      final a = await _repo.accesosReporte(rep.id);
      final lineas = a.accesos.map(_fechaHora).join('\n');
      await Get.dialog(AlertDialog(
        title: Text('Veces abierto: ${a.vecesAbierto}'),
        content: Text(a.accesos.isEmpty ? 'Tu médico aún no ha abierto el reporte.' : lineas),
        actions: [TextButton(onPressed: () => Get.back(), child: const Text('Cerrar'))],
      ));
    } catch (e) {
      Get.snackbar('Error', ApiService.mensaje(e));
    }
  }

  static String _dos(int n) => n.toString().padLeft(2, '0');
  static String _fecha(DateTime d) => '${d.day}/${_dos(d.month)}/${d.year}';
  static String _fechaHora(DateTime d) => '${_fecha(d)} ${_dos(d.hour)}:${_dos(d.minute)}';
}
