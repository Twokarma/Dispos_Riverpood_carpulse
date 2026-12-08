import 'package:get/get.dart';
import '../../core/constants/app_routes.dart';
import 'home_controller.dart';
import 'sesion_controller.dart';

/// Pantalla de transición con skeleton: decide a dónde ir y carga los datos.
class CargandoController extends GetxController {
  @override
  void onReady() {
    super.onReady();
    _cargar();
  }

  Future<void> _cargar() async {
    final sesion = Get.find<SesionController>();
    final minimo = Future.delayed(const Duration(milliseconds: 600));

    if (sesion.perfilId.value == null) {
      final tiene = await sesion.iniciar();
      await minimo;
      if (tiene == null) {
        Get.offAllNamed(Routes.login); // error de red o consentimiento rechazado
        return;
      }
      if (!tiene) {
        Get.offAllNamed(Routes.perfil); // primera vez: pedir los datos
        return;
      }
    }
    await Get.find<HomeController>().cargar();
    await minimo;
    Get.offAllNamed(Routes.home);
  }
}
