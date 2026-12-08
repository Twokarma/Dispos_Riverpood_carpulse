import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../application/controllers/evaluacion_controller.dart';
import '../../core/constants/app_theme.dart';
import '../widgets/encabezado.dart';

class EvaluacionPage extends GetView<EvaluacionController> {
  const EvaluacionPage({super.key});

  Widget _numero(TextEditingController c, String hint, String sufijo) => TextField(
        controller: c,
        keyboardType: TextInputType.number,
        decoration: AppTheme.campo(hint: hint, sufijo: sufijo),
      );

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            const Encabezado(
                titulo: 'Nuevo chequeo',
                subtitulo: 'Completa estos datos para calcular tu riesgo:'),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                // Edad y sexo vienen del perfil.
                Obx(() => Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: AppColors.salvia, borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        const Icon(Icons.info_outline, color: AppColors.carbon),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              'Usaremos tu edad (${c.sesion.edad ?? '-'} años) y tu sexo '
                              '(${c.sesion.sexoTexto}) de tu perfil. Solo completa estos datos.',
                              style: const TextStyle(fontSize: 13, color: AppColors.carbon)),
                        ),
                      ]),
                    )),
                _Campo(
                  icono: Icons.monitor_heart_outlined,
                  titulo: 'Dolor torácico',
                  descripcion:
                      'Tipo de dolor en el pecho, de 0 a 3, según la valoración de tu médico.',
                  hijo: Obx(() => Row(children: [
                        for (var i = 0; i < 4; i++)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: i < 3 ? 8 : 0),
                              child: GestureDetector(
                                onTap: () => c.cp.value = i,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  height: 46,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: c.cp.value == i
                                        ? AppColors.naranja
                                        : Colors.white.withOpacity(0.6),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: c.cp.value == i
                                            ? AppColors.naranja
                                            : AppColors.carbon.withOpacity(0.2)),
                                  ),
                                  child: Text('$i',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          color: c.cp.value == i
                                              ? Colors.white
                                              : AppColors.carbon)),
                                ),
                              ),
                            ),
                          ),
                      ])),
                ),
                _Campo(
                  icono: Icons.speed,
                  titulo: 'Presión arterial en reposo',
                  descripcion:
                      'El número mayor de tu presión, medido en reposo. Entre 80 y 250.',
                  hijo: _numero(c.presion, 'Ej. 120', 'mmHg'),
                ),
                _Campo(
                  icono: Icons.bloodtype_outlined,
                  titulo: 'Colesterol total',
                  descripcion:
                      'Colesterol total en sangre, de un examen de laboratorio. Entre 100 y 600.',
                  hijo: _numero(c.colesterol, 'Ej. 200', 'mg/dL'),
                ),
                _Campo(
                  icono: Icons.favorite_border,
                  titulo: 'Frecuencia cardíaca máxima',
                  descripcion:
                      'El pulso más alto que alcanzaste al hacer ejercicio o una prueba de esfuerzo. Entre 60 y 220.',
                  hijo: _numero(c.frecuencia, 'Ej. 150', 'lpm'),
                ),
                _Campo(
                  icono: Icons.water_drop_outlined,
                  titulo: 'Glucosa en ayunas',
                  descripcion: 'Actívalo si tu glucosa en ayunas supera los 120 mg/dL.',
                  hijo: _Interruptor(
                      valor: c.glucosaAlta, si: 'Sí, mayor a 120', no: 'No, 120 o menos'),
                ),
                _Campo(
                  icono: Icons.directions_run,
                  titulo: 'Angina por ejercicio',
                  descripcion: 'Dolor u opresión en el pecho que aparece al hacer ejercicio.',
                  hijo: _Interruptor(
                      valor: c.anginaEjercicio, si: 'Sí, la he sentido', no: 'No'),
                ),
                const SizedBox(height: 8),
                Obx(() => SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: c.enviando.value ? null : c.enviar,
                        child: c.enviando.value
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white))
                            : const Text('Calcular riesgo'),
                      ),
                    )),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Tarjeta con padding: icono + título, descripción corta y el campo.
class _Campo extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String descripcion;
  final Widget hijo;
  const _Campo(
      {required this.icono,
      required this.titulo,
      required this.descripcion,
      required this.hijo});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: AppColors.carbon, borderRadius: BorderRadius.circular(12)),
            child: Icon(icono, size: 20, color: AppColors.naranja),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(titulo,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.carbon))),
        ]),
        const SizedBox(height: 10),
        Text(descripcion,
            style: TextStyle(fontSize: 13, color: AppColors.carbon.withOpacity(0.65))),
        const SizedBox(height: 14),
        hijo,
      ]),
    );
  }
}

class _Interruptor extends StatelessWidget {
  final RxBool valor;
  final String si;
  final String no;
  const _Interruptor({required this.valor, required this.si, required this.no});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Row(children: [
          Expanded(
            child: Text(valor.value ? si : no,
                style: const TextStyle(fontSize: 15, color: AppColors.carbon)),
          ),
          Switch(
            value: valor.value,
            onChanged: (v) => valor.value = v,
            thumbColor: WidgetStateProperty.resolveWith((s) =>
                s.contains(WidgetState.selected) ? Colors.white : AppColors.carbon),
            trackColor: WidgetStateProperty.resolveWith((s) =>
                s.contains(WidgetState.selected) ? AppColors.naranja : AppColors.salvia),
            trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
          ),
        ]));
  }
}
