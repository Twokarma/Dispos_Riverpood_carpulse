import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import '../../core/constants/app_routes.dart';
import '../providers/app_providers.dart';

/// El estado es true mientras se inicia sesión.
class LoginNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> entrarConGoogle() async {
    final auth = ref.read(authServiceProvider);
    state = true;
    try {
      final ok = await auth.loginGoogle();
      if (!ref.mounted) return;
      if (!ok) {
        Get.snackbar('Error', auth.ultimoError ?? 'Inicio de sesión cancelado');
        return;
      }
      Get.offAllNamed(Routes.cargando);
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

final loginProvider =
    NotifierProvider.autoDispose<LoginNotifier, bool>(LoginNotifier.new);
