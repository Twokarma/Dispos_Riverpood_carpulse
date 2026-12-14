import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/auth_service.dart';

/// Servicio de Google (sin estado propio).
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

class AuthState {
  const AuthState({this.cargando = false, this.error});
  final bool cargando;
  final String? error;
}

/// Inicio de sesión con Google. La navegación la decide la pantalla, no el notifier.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  /// true si el usuario eligió una cuenta.
  Future<bool> loginGoogle() async {
    state = const AuthState(cargando: true);
    try {
      final cuenta = await ref.read(authServiceProvider).signIn();
      if (!ref.mounted) return false;
      state = AuthState(error: cuenta == null ? 'Inicio de sesión cancelado' : null);
      return cuenta != null;
    } catch (e) {
      if (ref.mounted) state = AuthState(error: '$e');
      return false;
    }
  }
}

final authProvider = NotifierProvider.autoDispose<AuthNotifier, AuthState>(AuthNotifier.new);

