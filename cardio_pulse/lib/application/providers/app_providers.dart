import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import '../../data/datasources/api_service.dart';
import '../../data/datasources/auth_service.dart';
import '../../domain/repositories/registro_repository.dart';

// Puente temporal: entregan las mismas instancias que registra GetX.
final authServiceProvider = Provider<AuthService>((ref) => Get.find());
final apiServiceProvider = Provider<ApiService>((ref) => Get.find());
final registroRepositoryProvider = Provider<RegistroRepository>((ref) => Get.find());
