import 'package:get/get.dart';
import '../../presentation/pages/cargando_page.dart';
import '../../presentation/pages/consulta_page.dart';
import '../../presentation/pages/cuenta_page.dart';
import '../../presentation/pages/evaluacion_page.dart';
import '../../presentation/pages/graficas_page.dart';
import '../../presentation/pages/home.dart';
import '../../presentation/pages/login_page.dart';
import '../../presentation/pages/perfil_page.dart';
import '../../presentation/pages/reportes_page.dart';
import '../../presentation/pages/resultado_page.dart';
import '../../presentation/widgets/skeleton.dart';
import '../../application/controllers/cargando_controller.dart';
import '../../application/controllers/consulta_controller.dart';
import '../../application/controllers/cuenta_controller.dart';
import '../../application/controllers/evaluacion_controller.dart';
import '../../application/controllers/graficas_controller.dart';
import '../../application/controllers/perfil_controller.dart';
import '../../application/controllers/reportes_controller.dart';
import '../../application/controllers/resultado_controller.dart';
import '../constants/app_routes.dart';

class AppPages {
  static final pages = <GetPage>[
    GetPage(
        name: Routes.login,
        page: () => const LoginPage()),
    // Esta pantalla ya es un skeleton completo (transición tras el login o el perfil).
    GetPage(
        name: Routes.cargando,
        page: () => const CargandoPage(),
        binding: BindingsBuilder(() => Get.put(CargandoController()))),
    GetPage(
        name: Routes.perfil,
        page: () => const PerfilPage(),
        binding: BindingsBuilder(() => Get.lazyPut(() => PerfilController()))),
    // Viene de la pantalla de carga, que ya muestra el skeleton.
    GetPage(name: Routes.home, page: () => const HomePage()),
    // Pantallas que se abren desde otra: skeleton al entrar.
    GetPage(
        name: Routes.evaluacion,
        page: () => const ConSkeleton(
            tipo: SkeletonTipo.formulario, child: EvaluacionPage()),
        binding: BindingsBuilder(() => Get.lazyPut(() => EvaluacionController()))),
    GetPage(
        name: Routes.resultado,
        page: () => const ConSkeleton(
            tipo: SkeletonTipo.resultado, child: ResultadoPage()),
        binding: BindingsBuilder(() => Get.lazyPut(() => ResultadoController()))),
    GetPage(
        name: Routes.graficas,
        page: () => const ConSkeleton(
            tipo: SkeletonTipo.graficas, child: GraficasPage()),
        binding: BindingsBuilder(() => Get.lazyPut(() => GraficasController()))),
    GetPage(
        name: Routes.cuenta,
        page: () => const ConSkeleton(
            tipo: SkeletonTipo.lista, child: CuentaPage()),
        binding: BindingsBuilder(() => Get.lazyPut(() => CuentaController()))),
    GetPage(
        name: Routes.reportes,
        page: () => const ConSkeleton(
            tipo: SkeletonTipo.lista, child: ReportesPage()),
        binding: BindingsBuilder(() => Get.lazyPut(() => ReportesController()))),
    GetPage(
        name: Routes.consulta,
        page: () => const ConSkeleton(
            tipo: SkeletonTipo.formulario, child: ConsultaPage()),
        binding: BindingsBuilder(() => Get.lazyPut(() => ConsultaController()))),
  ];
}
