import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../application/controllers/perfil_controller.dart';
import '../../core/constants/app_theme.dart';

class PerfilPage extends GetView<PerfilController> {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final colorError = AppColors.elevado;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                        color: AppColors.carbon, borderRadius: BorderRadius.circular(20)),
                    child: const Icon(Icons.favorite, color: AppColors.naranja, size: 34),
                  ),
                  const SizedBox(height: 18),
                  const Text('Cuéntanos sobre ti',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.05)),
                  const SizedBox(height: 8),
                  Text(
                      'Usamos estos datos para personalizar tus chequeos. Solo te los pedimos una vez.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.carbon.withOpacity(0.7))),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                        color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(28)),
                    child: Form(
                      key: c.formKey,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        TextFormField(
                          controller: c.nombreCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: AppTheme.campo(label: 'Nombre', icono: Icons.person_outline),
                          validator: (v) =>
                              (v == null || v.trim().length < 2) ? 'Escribe tu nombre' : null,
                        ),
                        const SizedBox(height: 18),
                        Obx(() => InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => c.elegirFecha(context),
                              child: InputDecorator(
                                decoration: AppTheme.campo(
                                    label: 'Fecha de nacimiento',
                                    icono: Icons.cake_outlined,
                                    error: c.errorFecha.value),
                                child: Text(
                                  c.nacimiento.value == null ? 'Toca para elegir' : c.fechaTexto,
                                  style: TextStyle(
                                      fontSize: 16,
                                      color: c.nacimiento.value == null
                                          ? AppColors.carbon.withOpacity(0.45)
                                          : AppColors.carbon),
                                ),
                              ),
                            )),
                        const SizedBox(height: 18),
                        Text('Sexo', style: TextStyle(color: AppColors.carbon.withOpacity(0.7))),
                        const SizedBox(height: 8),
                        Obx(() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(
                                    child: _OpcionSexo(
                                        icono: Icons.female,
                                        texto: 'Mujer',
                                        activo: c.sexo.value == 0,
                                        onTap: () {
                                          c.sexo.value = 0;
                                          c.errorSexo.value = null;
                                        })),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: _OpcionSexo(
                                        icono: Icons.male,
                                        texto: 'Hombre',
                                        activo: c.sexo.value == 1,
                                        onTap: () {
                                          c.sexo.value = 1;
                                          c.errorSexo.value = null;
                                        })),
                              ]),
                              if (c.errorSexo.value != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6, left: 12),
                                  child: Text(c.errorSexo.value!,
                                      style: TextStyle(color: colorError, fontSize: 12)),
                                ),
                            ])),
                        const SizedBox(height: 24),
                        Obx(() => SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: c.cargando.value ? null : c.guardar,
                                child: c.cargando.value
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2.5, color: Colors.white))
                                    : const Text('Guardar y continuar'),
                              ),
                            )),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OpcionSexo extends StatelessWidget {
  final IconData icono;
  final String texto;
  final bool activo;
  final VoidCallback onTap;
  const _OpcionSexo(
      {required this.icono, required this.texto, required this.activo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: activo ? AppColors.naranja : Colors.white.withOpacity(0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: activo ? AppColors.naranja : AppColors.carbon.withOpacity(0.25)),
        ),
        child: Column(children: [
          Icon(icono, size: 28, color: activo ? Colors.white : AppColors.carbon),
          const SizedBox(height: 4),
          Text(texto,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: activo ? Colors.white : AppColors.carbon)),
        ]),
      ),
    );
  }
}
