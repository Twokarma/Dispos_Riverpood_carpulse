import 'package:app_cardibascular/application/notifiers/registro_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers/auth_provider.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';

/// Menú lateral con la información del usuario y la opción de cambiar de cuenta.
class MenuUsuario extends ConsumerWidget {
  const MenuUsuario({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(registroProvider).perfil;
    final cuenta = ref.read(authServiceProvider).googleSignIn.currentUser;
    final nombre = (perfil == null || perfil.alias.isEmpty) ? 'Usuario' : perfil.alias;
    final edad = perfil?.edad;
    final nac = perfil?.nacimiento;
    final sexoTxt = perfil?.sexoTexto ?? '';
    final foto = cuenta?.photoUrl;

    return Theme(
      data: AppTheme.oscuro(),
      child: Drawer(
        backgroundColor: AppColors.negro,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(28))),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(
                  child: Text('Tu perfil',
                      style: TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textoClaro)),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textoClaro),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
              Text('Tu información y tu cuenta:',
                  style: TextStyle(color: AppColors.textoClaro.withValues(alpha: 0.7))),
              const SizedBox(height: 24),
              Row(children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.amarillo,
                  backgroundImage: foto != null ? NetworkImage(foto) : null,
                  child: foto == null
                      ? Text(nombre[0].toUpperCase(),
                          style: const TextStyle(
                              color: AppColors.negro, fontSize: 22, fontWeight: FontWeight.w800))
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textoClaro)),
                    if (cuenta != null)
                      Text(cuenta.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13, color: AppColors.textoClaro.withValues(alpha: 0.65))),
                  ]),
                ),
              ]),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(children: [
                    _Fila(
                        icono: Icons.cake_outlined,
                        titulo: 'Edad',
                        valor: edad == null ? '—' : '$edad años'),
                    _Fila(
                        icono: Icons.calendar_month_outlined,
                        titulo: 'Fecha de nacimiento',
                        valor: nac == null ? '—' : Fmt.fechaLarga(nac)),
                    _Fila(
                        icono: Icons.person_outline,
                        titulo: 'Sexo',
                        valor: sexoTxt.isEmpty ? '—' : sexoTxt),
                    const SizedBox(height: 10),
                    _Acceso(
                      icono: Icons.event_available_outlined,
                      titulo: 'Preparar mi consulta',
                      onTap: () => _ir(context, Routes.consulta),
                    ),
                    _Acceso(
                      icono: Icons.share_outlined,
                      titulo: 'Reportes para mi médico',
                      onTap: () => _ir(context, Routes.reportes),
                    ),
                    _Acceso(
                      icono: Icons.manage_accounts_outlined,
                      titulo: 'Mi cuenta y mis datos',
                      onTap: () => _ir(context, Routes.cuenta),
                    ),
                  ]),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Capturamos todo antes de cerrar el menú: al cerrarlo, ref ya no sirve.
                    final nav = Navigator.of(context);
                    final notifier = ref.read(registroProvider.notifier);
                    nav.pop();
                    final ok = await notifier.cambiarCuenta();
                    nav.pushNamedAndRemoveUntil(
                        ok ? Routes.cargando : Routes.login, (_) => false);
                  },
                  icon: const Icon(Icons.switch_account),
                  label: const Text('Cambiar cuenta de Google'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textoClaro,
                    side: BorderSide(color: AppColors.textoClaro.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final notifier = ref.read(registroProvider.notifier);
                    nav.pop();
                    await notifier.cerrarSesion();
                    nav.pushNamedAndRemoveUntil(Routes.login, (_) => false);
                  },
                  child: const Text('Cerrar sesión'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  /// Cierra el menú y abre la pantalla indicada.
  void _ir(BuildContext context, String ruta) {
    final nav = Navigator.of(context);
    nav.pop();
    nav.pushNamed(ruta);
  }
}

class _Acceso extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final VoidCallback onTap;
  const _Acceso({required this.icono, required this.titulo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(color: AppColors.textoClaro.withValues(alpha: 0.12)))),
        child: Row(children: [
          Icon(icono, color: AppColors.amarillo, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(titulo,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textoClaro)),
          ),
          Icon(Icons.chevron_right, color: AppColors.textoClaro.withValues(alpha: 0.6)),
        ]),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String valor;
  const _Fila({required this.icono, required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(color: AppColors.textoClaro.withValues(alpha: 0.12)))),
      child: Row(children: [
        Icon(icono, color: AppColors.amarillo, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo,
                style: TextStyle(fontSize: 12, color: AppColors.textoClaro.withValues(alpha: 0.6))),
            const SizedBox(height: 2),
            Text(valor,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textoClaro)),
          ]),
        ),
      ]),
    );
  }
}

