import 'package:app_cardibascular/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import '../../presentation/screens/cargando_page.dart';
import '../../presentation/screens/consulta_page.dart';
import '../../presentation/screens/cuenta_page.dart';
import '../../presentation/screens/evaluacion_page.dart';
import '../../presentation/screens/graficas_page.dart';
import '../../presentation/screens/home.dart';
import '../../presentation/screens/login_page.dart';
import '../../presentation/screens/perfil_page.dart';
import '../../presentation/screens/reportes_page.dart';
import '../../presentation/screens/resultado_page.dart';
import '../../presentation/widgets/skeleton.dart';

/// Claves globales: permiten mostrar diálogos y snackbars desde los notifiers.
final navigatorKey = GlobalKey<NavigatorState>();
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Mismo mapeo que AppPages de GetX; los skeletons se conservan.
final Map<String, Widget Function()> _paginas = {
  Routes.login: () => const LoginPage(),
  Routes.cargando: () => const CargandoPage(),
  Routes.perfil: () => const PerfilPage(),
  Routes.home: () => const HomePage(),
  Routes.evaluacion: () => const ConSkeleton(
        tipo: SkeletonTipo.formulario, child: EvaluacionPage()),
  Routes.resultado: () => const ConSkeleton(
        tipo: SkeletonTipo.resultado, child: ResultadoPage()),
  Routes.graficas: () => const ConSkeleton(
        tipo: SkeletonTipo.graficas, child: GraficasPage()),
  Routes.cuenta: () => const ConSkeleton(tipo: SkeletonTipo.lista, child: CuentaPage()),
  Routes.reportes: () => const ConSkeleton(
        tipo: SkeletonTipo.lista, child: ReportesPage()),
  Routes.consulta: () => const ConSkeleton(
        tipo: SkeletonTipo.formulario, child: ConsultaPage()),
};

Route<dynamic>? generarRuta(RouteSettings settings) {
  final pagina = _paginas[settings.name];
  if (pagina == null) return null;
  return PageRouteBuilder(
    settings: settings,
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => pagina(),
    transitionsBuilder: (_, animacion, _, hijo) =>
        FadeTransition(opacity: animacion, child: hijo),
  );
}

/// Aviso inferior (reemplaza Get.snackbar). Se llama desde notifiers, sin BuildContext.
void avisar(String titulo, String mensaje) {
  scaffoldMessengerKey.currentState?.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(mensaje),
      ],
    ),
  ));
}

/// Diálogo sin BuildContext (reemplaza Get.dialog). Devuelve null si no hay navegador.
Future<T?> mostrarDialogo<T>(WidgetBuilder builder) {
  final ctx = navigatorKey.currentContext;
  if (ctx == null) return Future.value(null);
  return showDialog<T>(context: ctx, builder: builder);
}


