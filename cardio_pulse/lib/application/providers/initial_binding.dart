import '../../data/repositories/registro_repository_impl.dart';
import 'package:get/get.dart';
import '../../domain/repositories/registro_repository.dart';
import '../../data/datasources/api_service.dart';
import '../../data/datasources/auth_service.dart';
import '../controllers/home_controller.dart';
import '../controllers/sesion_controller.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(AuthService(), permanent: true);
    Get.put(ApiService(), permanent: true);
    Get.put<RegistroRepository>(RegistroRepositoryImpl(), permanent: true);
    Get.put(SesionController(), permanent: true);
    Get.lazyPut(() => HomeController(), fenix: true);
  }
}
