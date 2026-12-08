
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Inicia sesión con Google y entrega el idToken que la API verifica.
class AuthService extends GetxService {
  final googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],

    // Android necesita serverClientId.
    // Web obtiene el Client ID desde web/index.html.
    serverClientId: kIsWeb
        ? null
        : dotenv.env['GOOGLE_SERVER_CLIENT_ID'],
  );

  final Rxn<GoogleSignInAccount> usuario =
      Rxn<GoogleSignInAccount>();

  bool get logueado => usuario.value != null;

  String? ultimoError;

  Future<bool> loginGoogle() async {
    try {
      ultimoError = null;
      usuario.value = await googleSignIn.signIn();
      return usuario.value != null;
    } catch (e) {
      ultimoError = '$e';
      return false;
    }
  }

  /// Obtiene el token vigente.
  Future<String?> idToken({bool forzar = false}) async {
    final u = googleSignIn.currentUser ??
        await googleSignIn.signInSilently();

    if (u == null) return null;

    if (forzar) await u.clearAuthCache();

    return (await u.authentication).idToken;
  }

  Future<void> logout() async {
    await googleSignIn.signOut();
    usuario.value = null;
  }
}
