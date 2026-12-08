import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/datasources/auth_service.dart';
import '../../data/models/registro_model.dart';
import '../../core/constants/app_routes.dart';
import 'sesion_controller.dart';

class HomeController extends GetxController {
  final _repo = Get.find<RegistroRepository>();
  final _sesion = Get.find<SesionController>();

  final registros = <RegistroModel>[].obs; // más reciente primero
  final ultimo = Rxn<RegistroModel>(); // el que muestra la pantalla de resultado
  final cargando = false.obs;

  RegistroModel? get reciente => registros.isEmpty ? null : registros.first;

  Future<void> cargar() async {
    final id = _sesion.perfilId.value;
    if (id == null) return;
    cargando.value = true;
    final r = await _sesion.conConsentimiento(() => _repo.historial(id));
    if (r != null) {
      r.sort((a, b) => b.fecha.compareTo(a.fecha));
      registros.assignAll(r);
    }
    cargando.value = false;
  }

  Future<RegistroModel?> evaluar(Map<String, dynamic> datos) async {
    final id = _sesion.perfilId.value;
    if (id == null) return null;
    cargando.value = true;
    final r = await _sesion.conConsentimiento(() => _repo.evaluar(datos, id));
    if (r != null) {
      await cargar();
      ultimo.value = (r.categoria.isNotEmpty || reciente == null) ? r : reciente;
    }
    cargando.value = false;
    return r;
  }

  void _limpiar() {
    _sesion.limpiar();
    registros.clear();
    ultimo.value = null;
  }

  Future<void> cerrarSesion() async {
    await Get.find<AuthService>().logout();
    _limpiar();
    Get.offAllNamed(Routes.login);
  }

  /// Cierra la sesión actual y abre el selector de cuentas de Google.
  Future<void> cambiarCuenta() async {
    final auth = Get.find<AuthService>();
    await auth.logout();
    _limpiar();
    if (await auth.loginGoogle()) {
      Get.offAllNamed(Routes.cargando); // busca el perfil de la cuenta nueva
    } else {
      Get.offAllNamed(Routes.login);
    }
  }
}
