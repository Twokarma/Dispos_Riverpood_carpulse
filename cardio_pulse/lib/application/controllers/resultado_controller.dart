import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/models/registro_model.dart';
import 'home_controller.dart';

class ResultadoController extends GetxController {
  final _repo = Get.find<RegistroRepository>();
  final registro = Get.find<HomeController>().ultimo;
  final consejos = <ConsejoModel>[].obs;
  final cargando = false.obs;

  @override
  void onInit() {
    super.onInit();
    cargarConsejos();
  }

  Future<void> cargarConsejos() async {
    final r = registro.value;
    if (r == null || r.factores.isEmpty) return;
    cargando.value = true;
    try {
      consejos.assignAll(await _repo.consejos(r.factores));
    } catch (_) {
      // Los consejos son opcionales; el resultado ya se muestra sin ellos.
    }
    cargando.value = false;
  }
}
