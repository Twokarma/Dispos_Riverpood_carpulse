import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/registro_repository_impl.dart';
import '../../data/services/api_service.dart';
import '../../domain/repositories/registro_repository.dart';
import 'auth_provider.dart';

/// Cliente HTTP (usa la sesión de Google para el token).
final apiServiceProvider = Provider<ApiService>(
  (ref) => ApiService(ref.watch(authServiceProvider)),
);

/// Único punto de acceso a la API. Las pantallas no llaman a Dio directamente.
final registroRepositoryProvider = Provider<RegistroRepository>(
  (ref) => RegistroRepositoryImpl(ref.watch(apiServiceProvider)),
);

