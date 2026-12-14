import 'package:app_cardibascular/application/notifiers/registro_notifier.dart';
import 'package:app_cardibascular/core/router/app_routes.dart' show Routes;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/resultado_notifier.dart';
//import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/chip_categoria.dart';
import '../widgets/encabezado.dart';
import '../widgets/grafica_rueda.dart';
import '../widgets/skeleton.dart';

class ResultadoPage extends ConsumerStatefulWidget {
  const ResultadoPage({super.key});

  @override
  ConsumerState<ResultadoPage> createState() => _ResultadoPageState();
}

class _ResultadoPageState extends ConsumerState<ResultadoPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final r = ref.read(registroProvider).ultimo;
      if (r != null) ref.read(resultadoProvider.notifier).cargarConsejos(r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(registroProvider).ultimo;
    final consejos = ref.watch(resultadoProvider);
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
                            color: AppColors.cremaClaro,
                            borderRadius: BorderRadius.circular(28)),
                        child: Column(children: [
                          GraficaRueda(porcentaje: r.probabilidad),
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
                        hijo: () {
                          if (consejos.cargando) return const SkeletonLista(items: 3);
                          if (consejos.consejos.isEmpty) {
                            return Text('Sin consejos por ahora.',
                                style: TextStyle(color: AppColors.carbon.withValues(alpha: 0.6)));
                          }
                          return Column(children: [
                            for (final c in consejos.consejos)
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
                                            color: AppColors.naranja, shape: BoxShape.circle),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(c.area,
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.carbon)),
                                              Text(c.texto,
                                                  style: TextStyle(
                                                      fontSize: 13,
                                                      color: AppColors.carbon.withValues(alpha: 0.75))),
                                            ]),
                                      ),
                                    ]),
                              ),
                          ]);
                        }(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                            'Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.carbon.withValues(alpha: 0.6))),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(context)
                              .popUntil(ModalRoute.withName(Routes.home)),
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
          color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.carbon)),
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
          decoration: BoxDecoration(color: c.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(f.aumenta ? Icons.arrow_upward : Icons.arrow_downward, size: 18, color: c),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(f.etiqueta,
              style: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.carbon)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration:
              BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
          child: Text(f.aumenta ? 'AUMENTA' : 'DISMINUYE',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c)),
        ),
      ]),
    );
  }
}


