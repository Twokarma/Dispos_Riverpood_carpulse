import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Inicia sesión con Google y entrega el idToken que la API verifica.
/// Clase plana: el estado vive en AuthNotifier (Riverpod), no aquí.
class AuthService {
  final GoogleSignIn googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    // Android necesita serverClientId; Web lo toma de web/index.html.
    serverClientId: kIsWeb ? null : dotenv.env['GOOGLE_SERVER_CLIENT_ID'],
  );

  Future<GoogleSignInAccount?> signIn() => googleSignIn.signIn();

  /// Token vigente. Con [forzar] limpia la caché y pide uno nuevo.
  Future<String?> idToken({bool forzar = false}) async {
    final u = googleSignIn.currentUser ?? await googleSignIn.signInSilently();
    if (u == null) return null;
    if (forzar) await u.clearAuthCache();
    return (await u.authentication).idToken;
  }

  Future<void> logout() => googleSignIn.signOut();
}

