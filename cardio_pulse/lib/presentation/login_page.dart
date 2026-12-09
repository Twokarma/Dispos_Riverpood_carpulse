import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/controllers/login_notifier.dart';
import 'theme/app_theme.dart';

class LoginPage extends ConsumerWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El estado del LoginNotifier es un bool: true mientras se inicia sesión.
    final cargando = ref.watch(loginProvider);
    final notifier = ref.read(loginProvider.notifier);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: AppColors.negro, borderRadius: BorderRadius.circular(13)),
                          child: const Icon(Icons.favorite, color: AppColors.amarillo, size: 21),
                        ),
                        const SizedBox(width: 10),
                        const Text('CardioPulse',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 12),
                      const _Portada(),
                      const SizedBox(height: 20),
                      const _Titular(),
                      const SizedBox(height: 12),
                      Text(
                          'Calcula tu riesgo cardiovascular con un chequeo rutinario y sigue cómo evoluciona.',
                          style: TextStyle(
                              fontSize: 15,
                              height: 1.35,
                              color: AppColors.negro.withValues(alpha: 0.7))),
                      const SizedBox(height: 26),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: cargando ? null : notifier.entrarConGoogle,
                          icon: cargando
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5, color: Colors.white))
                              : const Icon(Icons.login),
                          label: const Text('Continuar con Google'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                          'Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.negro.withValues(alpha: 0.6))),
                    ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Titular grande con una palabra resaltada en amarillo.
class _Titular extends StatelessWidget {
  const _Titular();

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(
        fontSize: 36, fontWeight: FontWeight.w800, height: 1.15, color: AppColors.negro);
    return Text.rich(
      TextSpan(style: base, children: [
        const TextSpan(text: 'Conoce cómo está tu\n'),
        TextSpan(text: ' corazón ', style: base.copyWith(backgroundColor: AppColors.amarillo)),
      ]),
    );
  }
}

/// Ilustración de portada hecha con formas: tarjeta negra, tarjeta clara y cuadro amarillo.
class _Portada extends StatelessWidget {
  const _Portada();

  Widget _girar(double grados, Widget hijo) =>
      Transform.rotate(angle: grados * math.pi / 180, child: hijo);

  Widget _punto() => Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(color: AppColors.negro, shape: BoxShape.circle),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      width: double.infinity,
      child: Stack(children: [
        // Tarjeta clara con el pulso
        Positioned(
          left: 62,
          top: 52,
          child: _girar(
            7,
            Container(
              width: 150,
              height: 120,
              decoration: BoxDecoration(
                  color: AppColors.tarjeta, borderRadius: BorderRadius.circular(28)),
              child: const Icon(Icons.monitor_heart_outlined, size: 56, color: AppColors.negro),
            ),
          ),
        ),
        // Tarjeta negra
        Positioned(
          left: 6,
          top: 20,
          child: _girar(
            -9,
            Container(
              width: 150,
              height: 140,
              decoration: BoxDecoration(
                  color: AppColors.negro, borderRadius: BorderRadius.circular(34)),
              child: const Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Icon(Icons.favorite, color: AppColors.amarillo, size: 30),
                ),
              ),
            ),
          ),
        ),
        // Cuadro amarillo con el corazón
        Positioned(
          right: 18,
          top: 62,
          child: _girar(
            8,
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                  color: AppColors.amarillo, borderRadius: BorderRadius.circular(28)),
              child: const Icon(Icons.favorite_rounded, color: AppColors.negro, size: 48),
            ),
          ),
        ),
        // Flechas y puntos decorativos
        Positioned(
          left: 70,
          bottom: 30,
          child: _girar(-10, const Icon(Icons.arrow_upward_rounded, size: 46, color: Colors.white)),
        ),
        Positioned(
          left: 128,
          bottom: 24,
          child: _girar(
              -35, const Icon(Icons.arrow_downward_rounded, size: 46, color: AppColors.amarillo)),
        ),
        Positioned(right: 52, bottom: 32, child: _punto()),
        Positioned(left: 8, bottom: 60, child: _punto()),
      ]),
    );
  }
}