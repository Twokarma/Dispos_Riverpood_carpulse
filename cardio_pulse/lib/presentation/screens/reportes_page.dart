import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/reportes_notifier.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/reporte_model.dart';
import '../widgets/panel_pantalla.dart';
import '../widgets/skeleton.dart';

class ReportesPage extends ConsumerStatefulWidget {
  const ReportesPage({super.key});

  @override
  ConsumerState<ReportesPage> createState() => _ReportesPageState();
}

class _ReportesPageState extends ConsumerState<ReportesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(reportesProvider.notifier).cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(reportesProvider);
    final notifier = ref.read(reportesProvider.notifier);

    return PanelPantalla(
      titulo: 'Para mi médico',
      subtitulo: 'Enlaces temporales para que tu médico vea tu reporte:',
      onRefresh: notifier.cargar,
      boton: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: st.creando ? null : notifier.crear,
          icon: st.creando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
              : const Icon(Icons.share_outlined),
          label: Text(st.creando ? 'Creando...' : 'Crear enlace'),
        ),
      ),
      children: [
        TarjetaPanel(
          titulo: 'Vigencia del enlace',
          icono: Icons.timer_outlined,
          hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              for (final d in ReportesNotifier.diasDisponibles)
                ChoiceChip(
                  label: Text('$d días'),
                  selected: st.dias == d,
                  selectedColor: AppColors.naranja,
                  labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: st.dias == d ? Colors.white : AppColors.carbon),
                  onSelected: (_) => notifier.elegirDias(d),
                ),
            ]),
            const SizedBox(height: 10),
            const NotaPanel(
                'El enlace caduca solo. Puedes revocarlo antes desde la lista. Tu médico no necesita cuenta.'),
          ]),
        ),
        if (st.cargando && st.reportes.isEmpty)
          const SkeletonLista(items: 3, sobreSalvia: true)
        else if (st.reportes.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text('No tienes enlaces activos.',
                  style: TextStyle(color: AppColors.carbon.withValues(alpha: 0.7))),
            ),
          )
        else
          Column(children: [
            for (final r in st.reportes)
              _TarjetaReporte(
                reporte: r,
                onAccesos: () => notifier.verAccesos(r),
                onRevocar: () => notifier.revocar(r),
              ),
          ]),
      ],
    );
  }
}

class _TarjetaReporte extends StatelessWidget {
  final ReporteModel reporte;
  final VoidCallback onAccesos;
  final VoidCallback onRevocar;
  const _TarjetaReporte(
      {required this.reporte, required this.onAccesos, required this.onRevocar});

  @override
  Widget build(BuildContext context) {
    final f = reporte.expiraEn;
    final texto = 'Vence el ${f.day}/${f.month.toString().padLeft(2, '0')}/${f.year}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
      decoration:
          BoxDecoration(color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.description_outlined,
              color: reporte.vigente ? AppColors.naranja : Colors.grey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(reporte.vigente ? 'Enlace activo' : 'Enlace vencido',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.carbon)),
          ),
        ]),
        const SizedBox(height: 4),
        Text(texto, style: TextStyle(fontSize: 12, color: AppColors.carbon.withValues(alpha: 0.65))),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: onAccesos, child: const Text('Ver accesos')),
          TextButton(
            onPressed: onRevocar,
            style: TextButton.styleFrom(foregroundColor: AppColors.elevado),
            child: const Text('Revocar'),
          ),
        ]),
      ]),
    );
  }
}

