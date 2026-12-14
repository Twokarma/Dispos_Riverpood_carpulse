import 'package:app_cardibascular/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/notifiers/registro_notifier.dart';
import '../widgets/skeleton.dart';

/// Transición con skeleton: decide a dónde ir y carga los datos.
class CargandoPage extends ConsumerStatefulWidget {
  const CargandoPage({super.key});

  @override
  ConsumerState<CargandoPage> createState() => _CargandoPageState();
}

class _CargandoPageState extends ConsumerState<CargandoPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cargar();
    });
  }

  Future<void> _cargar() async {
    final reg = ref.read(registroProvider.notifier);
    final minimo = Future.delayed(const Duration(milliseconds: 600));

    if (ref.read(registroProvider).perfil == null) {
      final tiene = await reg.cargarPerfil();
      await minimo;
      if (!mounted) return;
      if (tiene == null) {
        _ir(Routes.login); // error de red o consentimiento rechazado
        return;
      }
      if (!tiene) {
        _ir(Routes.perfil); // primera vez: pedir los datos
        return;
      }
    }
    await reg.cargarHistorial();
    await minimo;
    if (!mounted) return;
    _ir(Routes.home);
  }

  void _ir(String ruta) {
    Navigator.pushNamedAndRemoveUntil(context, ruta, (_) => false);
  }

  @override
  Widget build(BuildContext context) => const PantallaSkeleton();
}


