import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../application/controllers/resultado_controller.dart';
//import '../application/routes/app_routes.dart';

import '../../core/constants/app_routes.dart';
import 'theme/app_theme.dart';
import 'widgets/chip_categoria.dart';
import 'widgets/encabezado.dart';
import 'widgets/grafica_rueda.dart';
import 'widgets/skeleton.dart';

class ResultadoPage extends GetView<ResultadoController> {
  const ResultadoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final r = controller.registro.value;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Encabezado(
                titulo: 'Resultado',
                subtitulo: r == null ? null : 'Chequeo del ${Fmt.fechaLarga(r.fecha)}'),
            Expanded(
              child: r == null
                  ? const Center(child: Text('Sin resultado'))
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        decoration: BoxDecoration(
                            color: AppColors.negro,
                            borderRadius: BorderRadius.circular(32)),
                        child: Column(children: [
                          GraficaRueda(porcentaje: r.probabilidad, conFondo: false),
                          const SizedBox(height: 14),
                          ChipCategoria(r.categoria),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      if (r.factores.isNotEmpty)
                        _Seccion(
                          titulo: 'Qué influyó más',
                          hijo: Column(children: [
                            for (final f in r.factores) _FilaFactor(factor: f),
                          ]),
                        ),
                      _Seccion(
                        titulo: 'Consejos',
                        hijo: Obx(() {
                          if (controller.cargando.value) return const SkeletonLista(items: 3);
                          if (controller.consejos.isEmpty) {
                            return Text('Sin consejos por ahora.',
                                style: TextStyle(color: AppColors.negro.withOpacity(0.6)));
                          }
                          return Column(children: [
                            for (final c in controller.consejos)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        margin: const EdgeInsets.only(top: 6),
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                            color: AppColors.negro, shape: BoxShape.circle),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(c.area,
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.negro)),
                                              Text(c.texto,
                                                  style: TextStyle(
                                                      fontSize: 13,
                                                      color: AppColors.negro.withOpacity(0.75))),
                                            ]),
                                      ),
                                    ]),
                              ),
                          ]);
                        }),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                            'Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.negro.withOpacity(0.6))),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () =>
                              Get.until((route) => route.settings.name == Routes.home),
                          child: const Text('Volver al inicio'),
                        ),
                      ),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  final String titulo;
  final Widget hijo;
  const _Seccion({required this.titulo, required this.hijo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.tarjeta, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.negro)),
        const SizedBox(height: 10),
        hijo,
      ]),
    );
  }
}

class _FilaFactor extends StatelessWidget {
  final dynamic factor;
  const _FilaFactor({required this.factor});

  @override
  Widget build(BuildContext context) {
    final f = factor;
    final c = f.aumenta ? AppColors.elevado : AppColors.bajo;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: c.withOpacity(0.15), shape: BoxShape.circle),
          child: Icon(f.aumenta ? Icons.arrow_upward : Icons.arrow_downward,
              size: 18, color: c),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(f.etiqueta,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.negro)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: c.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Text(f.aumenta ? 'AUMENTA' : 'DISMINUYE',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c)),
        ),
      ]),
    );
  }
}
