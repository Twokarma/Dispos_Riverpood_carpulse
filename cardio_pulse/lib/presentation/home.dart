import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../application/controllers/home_controller.dart';
import '../application/controllers/sesion_controller.dart';
//import '../application/routes/app_routes.dart';

import '../../core/constants/app_routes.dart';
import 'theme/app_theme.dart';
import 'widgets/barra_inferior.dart';
import 'widgets/chip_categoria.dart';
import 'widgets/grafica_rueda.dart';
import 'widgets/menu_usuario.dart';
import 'widgets/skeleton.dart';
import 'widgets/tarjeta_dato.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  SesionController get sesion => Get.find<SesionController>();

  void _abrirDetalle(dynamic r) {
    Get.find<HomeController>().ultimo.value = r;
    Get.toNamed(Routes.resultado);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: AppColors.panel,
        endDrawer: const MenuUsuario(),
        bottomNavigationBar: const BarraInferior(actual: 0),
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            // Logo, fecha y menú
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: AppColors.negro, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.favorite, color: AppColors.amarillo, size: 24),
                ),
                const Spacer(),
                Text(Fmt.fechaHoy(),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.negro)),
                const SizedBox(width: 12),
                Builder(
                  builder: (ctx) => Material(
                    color: AppColors.tarjetaPanel,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Scaffold.of(ctx).openEndDrawer(),
                      child: const SizedBox(
                        width: 46,
                        height: 46,
                        child: Icon(Icons.menu_rounded, color: AppColors.negro),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            // Saludo
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Obx(() => Text(
                      sesion.alias.value.isEmpty ? 'Hola' : 'Hola, ${sesion.alias.value}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                          color: AppColors.negro))),
                  const SizedBox(height: 6),
                  Text('Estos son tus chequeos de riesgo cardiovascular:',
                      style: TextStyle(fontSize: 14, color: AppColors.negro.withOpacity(0.7))),
                ]),
              ),
            ),
            // Resumen, tarjeta de riesgo y lista
            Expanded(
              child: RefreshIndicator(
                color: AppColors.negro,
                backgroundColor: AppColors.amarillo,
                onRefresh: controller.cargar,
                child: Obx(() {
                  final r = controller.reciente;
                  final cargandoInicial =
                      controller.cargando.value && controller.registros.isEmpty;
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                    children: [
                      Row(children: [
                        Expanded(
                            child: TarjetaDato(
                                icono: Icons.event_note,
                                valor: '${controller.registros.length}',
                                etiqueta: 'Chequeos')),
                        const SizedBox(width: 10),
                        Expanded(
                            child: TarjetaDato(
                                icono: Icons.favorite,
                                colorIcono: AppColors.elevado,
                                valor: r == null ? '—' : '${r.porcentaje}%',
                                etiqueta: 'Último riesgo')),
                        const SizedBox(width: 10),
                        Expanded(
                            child: TarjetaDato(
                                icono: Icons.flag,
                                colorIcono:
                                    r == null ? Colors.grey : colorCategoria(r.categoria),
                                valor: r == null || r.categoria.isEmpty ? '—' : r.categoria,
                                etiqueta: 'Categoría')),
                      ]),
                      const SizedBox(height: 14),
                      // Tarjeta negra con el anillo del último chequeo
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 16, 14, 22),
                        decoration: BoxDecoration(
                            color: AppColors.negro, borderRadius: BorderRadius.circular(32)),
                        child: Column(children: [
                          Row(children: [
                            const Expanded(
                              child: Text('Último chequeo',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                            Material(
                              color: AppColors.amarillo,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: r == null ? null : () => _abrirDetalle(r),
                                child: const SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(Icons.north_east_rounded,
                                      color: AppColors.negro, size: 20),
                                ),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 14),
                          GraficaRueda(
                              porcentaje: r?.probabilidad ?? 0.0, conFondo: false, tamano: 190),
                          const SizedBox(height: 16),
                          if (r != null)
                            ChipCategoria(r.categoria)
                          else
                            Text('Aún no tienes chequeos',
                                style: TextStyle(
                                    fontSize: 13, color: Colors.white.withOpacity(0.7))),
                        ]),
                      ),
                      const SizedBox(height: 24),
                      const Text('Historial',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.negro)),
                      const SizedBox(height: 12),
                      if (cargandoInicial) const SkeletonLista(items: 5, sobreSalvia: true),
                      if (controller.registros.isEmpty && !controller.cargando.value)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text('Aún no tienes chequeos. Toca + para hacer el primero.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.negro.withOpacity(0.7))),
                          ),
                        ),
                      for (final e in controller.registros)
                        _TarjetaChequeo(registro: e, onTap: () => _abrirDetalle(e)),
                      const SizedBox(height: 8),
                      Text(
                          'Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.',
                          style: TextStyle(fontSize: 12, color: AppColors.negro.withOpacity(0.6))),
                    ],
                  );
                }),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Tarjeta de un chequeo: bloque de color con el % y la fecha.
class _TarjetaChequeo extends StatelessWidget {
  final dynamic registro;
  final VoidCallback onTap;
  const _TarjetaChequeo({required this.registro, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = registro;
    final color = colorCategoria(r.categoria);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.tarjetaPanel,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              Container(
                width: 68,
                height: 68,
                decoration:
                    BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('${r.porcentaje}%',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(Fmt.fechaCorta(r.fecha),
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.92),
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Riesgo ${r.categoria}',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.negro)),
                      const SizedBox(height: 2),
                      Text('Toca para ver el detalle',
                          style: TextStyle(fontSize: 12, color: AppColors.negro.withOpacity(0.6))),
                    ]),
              ),
              Container(
                width: 36,
                height: 36,
                decoration:
                    const BoxDecoration(color: AppColors.negro, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_forward_rounded,
                    color: AppColors.amarillo, size: 18),
              ),
              const SizedBox(width: 4),
            ]),
          ),
        ),
      ),
    );
  }
}
