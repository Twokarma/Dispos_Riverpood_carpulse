import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../application/controllers/graficas_controller.dart';
import '../../data/models/registro_model.dart';
import '../../core/constants/app_theme.dart';
import '../widgets/chip_categoria.dart';
import '../widgets/encabezado.dart';
import '../widgets/grafica_lineal.dart';
import '../widgets/grafica_rueda.dart';
import '../widgets/skeleton.dart';

class GraficasPage extends GetView<GraficasController> {
  const GraficasPage({super.key});

  static const _unidades = {'chol': 'mg/dl', 'trestbps': 'mmHg', 'thalach': 'lpm'};

  static String _fmtValor(double v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  /// Hoja inferior que explica cómo se calcula cada gráfica.
  void _info(String titulo, List<String> parrafos) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        decoration: const BoxDecoration(
            color: AppColors.cremaClaro,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.carbon.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Row(children: [
              const Icon(Icons.info_outline, color: AppColors.naranja),
              const SizedBox(width: 10),
              Expanded(
                child: Text(titulo,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.carbon)),
              ),
            ]),
            const SizedBox(height: 12),
            for (final p in parrafos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(p,
                    style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.carbon)),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: () => Get.back(), child: const Text('Entendido')),
            ),
          ]),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.oscuro(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: AppColors.carbon,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              const Encabezado(
                  titulo: 'Gráficas', subtitulo: 'Cómo evoluciona tu riesgo en el tiempo:'),
              const SizedBox(height: 8),
              // Pestañas Semana / Mes / Año
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Obx(() => Row(children: [
                      for (final e in const ['Semana', 'Mes', 'Año'].asMap().entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => controller.cambiarPeriodo(e.key),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                              decoration: BoxDecoration(
                                color: controller.periodo.value == e.key
                                    ? AppColors.naranja
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(e.value,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: controller.periodo.value == e.key
                                          ? Colors.white
                                          : AppColors.textoClaro)),
                            ),
                          ),
                        ),
                    ])),
              ),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(top: 16),
                  decoration: const BoxDecoration(
                      color: AppColors.salvia,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                    child: ListView(padding: const EdgeInsets.fromLTRB(16, 20, 16, 24), children: [
                      Obx(() {
                        if (controller.cargando.value && controller.serie.isEmpty) {
                          return const Column(children: [
                            SkeletonTarjeta(height: 250, sobreSalvia: true),
                            SkeletonTarjeta(height: 270, sobreSalvia: true),
                            SkeletonTarjeta(height: 90, sobreSalvia: true),
                          ]);
                        }
                        final n = controller.serie.length;
                        return Column(children: [
                          _Tarjeta(
                            titulo: 'Último riesgo',
                            onInfo: () => _info('Cómo se calcula el último riesgo', const [
                              'Es la probabilidad estimada en tu chequeo más reciente del período elegido.',
                              'La calcula un modelo de Machine Learning (Random Forest calibrado) con 8 datos: edad, sexo, tipo de dolor torácico, presión en reposo, colesterol, glucosa en ayunas, frecuencia cardíaca máxima y angina por ejercicio.',
                              'El anillo naranja muestra ese porcentaje sobre 100 %. Es una estimación educativa, no un diagnóstico.',
                            ]),
                            hijo: Center(child: GraficaRueda(porcentaje: controller.ultimo)),
                          ),
                          _Tarjeta(
                            titulo: 'Evolución de mi riesgo',
                            onInfo: () => _info('Cómo se calcula la evolución', const [
                              'Cada punto es un chequeo y su altura es la probabilidad de riesgo que calculó el modelo, de 0 a 100 %.',
                              'C1 es el chequeo más antiguo del período y el último número, el más reciente. Se muestran como máximo los 8 últimos.',
                              'El período (semana, mes o año) filtra los chequeos por su fecha. Para dibujar la línea hacen falta al menos 2 chequeos.',
                            ]),
                            hijo: n < 2
                                ? const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text(
                                        'Necesitas al menos 2 chequeos en este período.',
                                        style: TextStyle(color: AppColors.carbon)))
                                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    GraficaLineal(
                                        datos: controller.serie.toList(), etiqueta: 'C'),
                                    const SizedBox(height: 8),
                                    Text(
                                        'Cada punto es un chequeo: C1 es el más antiguo del período y C$n, el más reciente.',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.carbon.withOpacity(0.6))),
                                  ]),
                          ),
                          _Tarjeta(
                            titulo: 'Distribución por categoría',
                            onInfo: () => _info('Cómo se calcula la distribución', const [
                              'Cuenta cuántos chequeos del período caen en cada categoría, según su probabilidad de riesgo.',
                              'Bajo: menos de 20 %. Moderado: de 20 % a 49 %. Elevado: 50 % o más.',
                              'Estos umbrales son provisionales hasta que los valide un profesional de la salud.',
                            ]),
                            hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Wrap(spacing: 8, runSpacing: 4, children: [
                                for (final e in controller.distribucion.entries)
                                  Chip(
                                    label: Text('${e.key}: ${e.value}',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: colorCategoria(e.key))),
                                    backgroundColor: colorCategoria(e.key).withOpacity(0.15),
                                    side: BorderSide(color: colorCategoria(e.key)),
                                  ),
                              ]),
                              const SizedBox(height: 6),
                              Text('Bajo: menos de 20 %  ·  Moderado: 20 a 49 %  ·  Elevado: 50 % o más',
                                  style: TextStyle(
                                      fontSize: 12, color: AppColors.carbon.withOpacity(0.6))),
                            ]),
                          ),
                        ]);
                      }),
                      // Último chequeo frente al anterior (historial comparado)
                      Obx(() {
                        final c = controller.comparacion.value;
                        if (c == null) return const SizedBox.shrink();
                        final subio = c.diferenciaPuntos > 0;
                        return _Tarjeta(
                          titulo: 'Último frente al anterior',
                          onInfo: () => _info('Cómo se compara', const [
                            'Compara el chequeo más reciente con el inmediatamente anterior.',
                            'La diferencia está en puntos porcentuales de probabilidad. Las variables que cambiaron muestran el valor anterior y el nuevo.',
                          ]),
                          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              '${c.diferenciaPuntos > 0 ? '+' : ''}${c.diferenciaPuntos.toStringAsFixed(1)} puntos',
                              style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: c.diferenciaPuntos == 0
                                      ? AppColors.carbon
                                      : (subio ? AppColors.elevado : AppColors.bajo)),
                            ),
                            const SizedBox(height: 6),
                            Text(
                                'Pasó de ${(c.probAnterior * 100).round()} % a ${(c.probReciente * 100).round()} % de probabilidad.',
                                style: const TextStyle(color: AppColors.carbon)),
                            const SizedBox(height: 10),
                            if (c.cambios.isEmpty)
                              Text('Ninguna variable clínica cambió entre los dos chequeos.',
                                  style: TextStyle(color: AppColors.carbon.withOpacity(0.7)))
                            else
                              for (final ch in c.cambios)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                      '• ${FactorModel.nombres[ch.variable] ?? ch.variable}: ${ch.antes} → ${ch.despues}',
                                      style: const TextStyle(color: AppColors.carbon)),
                                ),
                          ]),
                        );
                      }),
                      // Valores clínicos en el tiempo (último valor y cuántos registros hay)
                      Obx(() {
                        if (controller.variables.isEmpty) return const SizedBox.shrink();
                        return _Tarjeta(
                          titulo: 'Mis valores clínicos',
                          onInfo: () => _info('Valores clínicos', const [
                            'Muestra el último valor registrado de cada variable en el período elegido.',
                            'Son los datos que guardaste en cada chequeo; no son un diagnóstico.',
                          ]),
                          hijo: Column(children: [
                            for (final e in controller.variables.entries)
                              if (e.value.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(children: [
                                    Expanded(
                                      child: Text(
                                          FactorModel.nombres[e.key] ?? e.key,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.carbon)),
                                    ),
                                    Text(
                                        '${_fmtValor(e.value.last)} ${_unidades[e.key] ?? ''}'.trim(),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.carbon)),
                                    const SizedBox(width: 8),
                                    Text('${e.value.length} reg.',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.carbon.withOpacity(0.6))),
                                  ]),
                                ),
                          ]),
                        );
                      }),
                      // Reporte en PDF
                      _Tarjeta(
                        titulo: 'Reporte en PDF',
                        icono: Icons.picture_as_pdf,
                        hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                              'Descarga un PDF con todos los chequeos que registraste: fecha, riesgo, categoría y tus valores.',
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.carbon.withOpacity(0.65))),
                          const SizedBox(height: 12),
                          Obx(() => SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: controller.generandoPdf.value
                                      ? null
                                      : controller.descargarPdf,
                                  icon: controller.generandoPdf.value
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2.2, color: Colors.white))
                                      : const Icon(Icons.download),
                                  label: Text(controller.generandoPdf.value
                                      ? 'Generando...'
                                      : 'Descargar PDF'),
                                ),
                              )),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta crema con título y, si se pasa [onInfo], el botón "i" de información.
class _Tarjeta extends StatelessWidget {
  final String titulo;
  final Widget hijo;
  final VoidCallback? onInfo;
  final IconData? icono;
  const _Tarjeta({required this.titulo, required this.hijo, this.onInfo, this.icono});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (icono != null) ...[
            Icon(icono, color: AppColors.elevado),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(titulo,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.carbon)),
          ),
          if (onInfo != null)
            InkWell(
              onTap: onInfo,
              borderRadius: BorderRadius.circular(20),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.info_outline, color: AppColors.naranja),
              ),
            ),
        ]),
        const SizedBox(height: 14),
        hijo,
      ]),
    );
  }
}
