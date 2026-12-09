import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/models/registro_model.dart';
import 'sesion_controller.dart';

/// Preparar la consulta: registrar la visita, guía de preguntas y recomendaciones.
class ConsultaController extends GetxController {
  final _repo = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();

  // Formulario de la consulta
  final fecha = Rxn<DateTime>();
  final profesional = TextEditingController();
  final motivo = TextEditingController();
  final notas = TextEditingController();
  final guardando = false.obs;

  // Opciones de los combos (cambia los nombres por tus doctores reales)
  static const doctores = [
    'Dra. Ana Pérez (Cardiología)',
    'Dr. Carlos Mamani (Cardiología)',
    'Dra. Lucía Rojas (Medicina interna)',
    'Dr. Jorge Quispe (Medicina general)',
  ];

  static const motivos = [
    'Control de rutina',
    'Control de presión arterial',
    'Dolor o molestia en el pecho',
    'Palpitaciones',
    'Falta de aire',
    'Mareos o desmayo',
    'Revisión de resultados',
  ];

  // Guía y recomendaciones
  final preguntas = <String>[].obs;
  final avisoGuia = ''.obs;
  final consejos = <ConsejoModel>[].obs;
  final fuenteConsejos = ''.obs; // gemini | reglas
  final cargandoGuia = false.obs;
  final cargandoConsejos = false.obs;

  @override
  void onInit() {
    super.onInit();
    fecha.value = DateTime.now();
    cargarGuia();
  }

  @override
  void onClose() {
    profesional.dispose();
    motivo.dispose();
    notas.dispose();
    super.onClose();
  }

  String? get _perfil => _sesion.perfilId.value;

  Future<void> cargarGuia() async {
    final id = _perfil;
    if (id == null) return;
    cargandoGuia.value = true;
    final g = await _sesion.conConsentimiento(() => _repo.guia(id));
    if (g != null) {
      preguntas.assignAll(((g['preguntas'] as List?) ?? []).map((e) => '$e'));
      avisoGuia.value = '${g['aviso'] ?? ''}';
    }
    cargandoGuia.value = false;
  }

  /// Pide consejos a Gemini (con consentimiento) o a las reglas locales si no hay clave.
  Future<void> recomendar() async {
    final id = _perfil;
    if (id == null) return;
    cargandoConsejos.value = true;
    final r = await _sesion.conConsentimiento(
      () => _repo.recomendaciones(id),
      tipo: 'gemini',
    );
    if (r != null) {
      fuenteConsejos.value = '${r['fuente'] ?? ''}';
      consejos.assignAll(((r['items'] as List?) ?? [])
          .map((e) => ConsejoModel('${e['area']}', '${e['texto']}'))
          .toList());
    }
    cargandoConsejos.value = false;
  }

  /// Registra la consulta en el servidor. Devuelve true si se guardó.
  Future<bool> guardar() async {
    final id = _perfil;
    final f = fecha.value;
    if (id == null || f == null) return false;
    guardando.value = true;
    final r = await _sesion.conConsentimiento(() => _repo.crearConsulta(
          perfilId: id,
          fecha: _iso(f),
          profesional: _vacioANulo(profesional.text),
          motivo: _vacioANulo(motivo.text),
          notas: _vacioANulo(notas.text),
        ));
    guardando.value = false;
    if (r == null) return false;
    Get.snackbar('Consulta guardada', 'Ya aparece en tu historial de consultas');
    profesional.clear();
    motivo.clear();
    notas.clear();
    return true;
  }

  Future<void> elegirFecha(BuildContext context) async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: fecha.value ?? hoy,
      firstDate: DateTime(hoy.year - 10),
      lastDate: hoy,
    );
    if (elegida != null) fecha.value = elegida;
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String? _vacioANulo(String s) => s.trim().isEmpty ? null : s.trim();
}