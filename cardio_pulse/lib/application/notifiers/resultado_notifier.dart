import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/registro_model.dart';
import '../providers/registro_provider.dart';

class ResultadoState {
  const ResultadoState({this.consejos = const [], this.cargando = false});
  final List<ConsejoModel> consejos;
  final bool cargando;
}

/// Consejos sueltos a partir de los factores del chequeo. Son opcionales.
class ResultadoNotifier extends Notifier<ResultadoState> {
  @override
  ResultadoState build() => const ResultadoState();

  Future<void> cargarConsejos(RegistroModel r) async {
    if (r.factores.isEmpty) return;
    state = const ResultadoState(cargando: true);
    try {
      final c = await ref.read(registroRepositoryProvider).consejos(r.factores);
      if (ref.mounted) state = ResultadoState(consejos: c);
    } catch (_) {
      // Sin consejos el resultado se muestra igual.
      if (ref.mounted) state = const ResultadoState();
    }
  }
}

final resultadoProvider =
    NotifierProvider.autoDispose<ResultadoNotifier, ResultadoState>(ResultadoNotifier.new);

