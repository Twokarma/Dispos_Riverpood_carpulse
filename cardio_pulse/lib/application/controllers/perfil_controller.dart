import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/constants/app_routes.dart';
import 'sesion_controller.dart';

class PerfilController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final nombreCtrl = TextEditingController();
  final nacimiento = Rxn<DateTime>();
  final sexo = RxnInt(); // 1 hombre, 0 mujer
  final errorFecha = RxnString();
  final errorSexo = RxnString();
  final cargando = false.obs;

  String get fechaTexto {
    final f = nacimiento.value;
    if (f == null) return '';
    return '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';
  }

  int _edad(DateTime n) {
    final h = DateTime.now();
    var e = h.year - n.year;
    if (h.month < n.month || (h.month == n.month && h.day < n.day)) e--;
    return e;
  }

  Future<void> elegirFecha(BuildContext context) async {
    final f = await showDatePicker(
      context: context,
      initialDate: nacimiento.value ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Fecha de nacimiento',
    );
    if (f != null) {
      nacimiento.value = f;
      errorFecha.value = null;
    }
  }

  bool _validar() {
    final okNombre = formKey.currentState!.validate();
    errorFecha.value = null;
    errorSexo.value = null;
    final n = nacimiento.value;
    if (n == null) {
      errorFecha.value = 'Elige tu fecha de nacimiento';
    } else {
      final e = _edad(n);
      if (e < 18 || e > 100) errorFecha.value = 'La edad debe estar entre 18 y 100 años';
    }
    if (sexo.value == null) errorSexo.value = 'Selecciona una opción';
    return okNombre && errorFecha.value == null && errorSexo.value == null;
  }

  Future<void> guardar() async {
    if (!_validar()) return;
    cargando.value = true;
    final ok = await Get.find<SesionController>()
        .crearPerfil(nombreCtrl.text.trim(), nacimiento.value!, sexo.value!);
    cargando.value = false;
    if (ok) Get.offAllNamed(Routes.cargando); // skeleton mientras carga el inicio
  }

  @override
  void onClose() {
    nombreCtrl.dispose();
    super.onClose();
  }
}
