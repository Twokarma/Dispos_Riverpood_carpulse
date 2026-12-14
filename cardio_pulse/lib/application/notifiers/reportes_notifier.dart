import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/router/app_router.dart';
import '../../data/models/reporte_model.dart';
import '../../data/services/api_service.dart';
import '../../domain/repositories/registro_repository.dart';
import '../providers/registro_provider.dart';
import 'registro_notifier.dart';

class ReportesState {
  const ReportesState({
    this.dias = 7,
    this.reportes = const [],
    this.cargando = false,
    this.creando = false,
  });

  final int dias;
  final List<ReporteModel> reportes;
  final bool cargando;
  final bool creando;

  ReportesState copyWith({int? dias, List<ReporteModel>? reportes, bool? cargando, bool? creando}) =>
      ReportesState(
        dias: dias ?? this.dias,
        reportes: reportes ?? this.reportes,
        cargando: cargando ?? this.cargando,
        creando: creando ?? this.creando,
      );
}

/// Reportes compartidos con el médico: crear enlace, listar, revocar y ver accesos.
class ReportesNotifier extends Notifier<ReportesState> {
  static const diasDisponibles = [7, 15, 30];

  @override
  ReportesState build() => const ReportesState();

  RegistroRepository get _repo => ref.read(registroRepositoryProvider);
  RegistroNotifier get _registro => ref.read(registroProvider.notifier);

  Future<void> cargar() async {
    state = state.copyWith(cargando: true);
    try {
      final lista = await _repo.reportes();
      if (ref.mounted) state = state.copyWith(reportes: lista);
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
    }
    if (ref.mounted) state = state.copyWith(cargando: false);
  }

  void elegirDias(int d) => state = state.copyWith(dias: d);

  /// Crea el enlace. El token solo se muestra y copia en este momento.
  Future<void> crear() async {
    final perfil = ref.read(registroProvider).perfil?.id;
    if (perfil == null) return;
    final dias = state.dias;
    state = state.copyWith(creando: true);
    final r = await _registro.conConsentimiento(
      () => _repo.crearReporte(perfil, dias: dias),
      tipo: 'compartir_reporte',
    );
    if (ref.mounted) state = state.copyWith(creando: false);
    if (r == null) return;

    await Clipboard.setData(ClipboardData(text: r.token));
    await mostrarDialogo<void>((c) => AlertDialog(
          title: const Text('Enlace creado'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Este código solo se muestra esta vez. Ya se copió al portapapeles.'),
              const SizedBox(height: 12),
              SelectableText(r.token, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
              const SizedBox(height: 12),
              Text('Vence el ${_fecha(r.expiraEn)}.'),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Entendido'))],
        ));
    await cargar();
  }

  Future<void> revocar(ReporteModel rep) async {
    final ok = await mostrarDialogo<bool>((c) => AlertDialog(
          title: const Text('Revocar enlace'),
          content: const Text('Tu médico ya no podrá abrir este reporte.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Revocar')),
          ],
        ));
    if (ok != true) return;
    try {
      await _repo.revocarReporte(rep.id);
      if (ref.mounted) {
        state = state.copyWith(reportes: [...state.reportes]..remove(rep));
      }
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
    }
  }

  Future<void> verAccesos(ReporteModel rep) async {
    try {
      final a = await _repo.accesosReporte(rep.id);
      final lineas = a.accesos.map(_fechaHora).join('\n');
      await mostrarDialogo<void>((c) => AlertDialog(
            title: Text('Veces abierto: ${a.vecesAbierto}'),
            content: Text(a.accesos.isEmpty ? 'Tu médico aún no ha abierto el reporte.' : lineas),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
          ));
    } catch (e) {
      avisar('Error', ApiService.mensaje(e));
    }
  }

  static String _dos(int n) => n.toString().padLeft(2, '0');
  static String _fecha(DateTime d) => '${d.day}/${_dos(d.month)}/${d.year}';
  static String _fechaHora(DateTime d) => '${_fecha(d)} ${_dos(d.hour)}:${_dos(d.minute)}';
}

final reportesProvider =
    NotifierProvider.autoDispose<ReportesNotifier, ReportesState>(ReportesNotifier.new);

