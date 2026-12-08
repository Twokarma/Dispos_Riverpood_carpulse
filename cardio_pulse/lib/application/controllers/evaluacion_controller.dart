import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_routes.dart';
import 'home_controller.dart';
import 'sesion_controller.dart';

/// Chequeo: la edad y el sexo se toman del perfil; aquí van las otras 6 variables.
class EvaluacionController extends GetxController {
  final sesion = Get.find<SesionController>();

  final presion = TextEditingController();
  final colesterol = TextEditingController();
  final frecuencia = TextEditingController();
  final cp = 0.obs; // 0..3
  final glucosaAlta = false.obs; // fbs
  final anginaEjercicio = false.obs; // exang
  final enviando = false.obs;

  int? _entero(TextEditingController c, String nombre, int min, int max) {
    final v = int.tryParse(c.text.trim());
    if (v == null || v < min || v > max) {
      Get.snackbar('Revisa $nombre', 'Debe ser un número entre $min y $max');
      return null;
    }
    return v;
  }

  Future<void> enviar() async {
    final edad = sesion.edad;
    final sexo = sesion.sexo.value;
    if (edad == null || sexo == null) {
      Get.snackbar('Perfil incompleto', 'Vuelve a iniciar sesión para cargar tu perfil');
      return;
    }
    final trestbps = _entero(presion, 'la presión', 80, 250);
    if (trestbps == null) return;
    final chol = _entero(colesterol, 'el colesterol', 100, 600);
    if (chol == null) return;
    final thalach = _entero(frecuencia, 'la frecuencia cardíaca', 60, 220);
    if (thalach == null) return;

    enviando.value = true;
    final r = await Get.find<HomeController>().evaluar({
      'age': edad,
      'sex': sexo,
      'cp': cp.value,
      'trestbps': trestbps,
      'chol': chol,
      'fbs': glucosaAlta.value ? 1 : 0,
      'thalach': thalach,
      'exang': anginaEjercicio.value ? 1 : 0,
    });
    enviando.value = false;
    if (r != null) Get.offNamed(Routes.resultado);
  }

  @override
  void onClose() {
    presion.dispose();
    colesterol.dispose();
    frecuencia.dispose();
    super.onClose();
  }
}
