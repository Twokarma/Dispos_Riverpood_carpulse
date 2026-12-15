import 'package:app_cardibascular/application/notifiers/registro_notifier.dart';
import 'package:app_cardibascular/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
//import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';

/// Reglas del formulario de perfil. Públicas para poder probarlas.
abstract final class PerfilPageValidacion {
  /// Límite de la API (api/app/schemas/registros.py → PerfilCreate.alias).
  static const maxNombre = 100;

  static final _caracteres = RegExp(r"^[\p{L}\p{M}' .\-]+$", unicode: true);
  static final _letra = RegExp(r'\p{L}', unicode: true);

  /// Nombre: obligatorio, hasta 100 caracteres, solo letras, espacios, apóstrofo,
  /// punto y guion, y al menos 2 letras.
  static String? nombre(String? v) {
    final t = normalizar(v ?? '');
    if (t.isEmpty) return 'Escribe tu nombre';
    if (t.length > maxNombre) return 'Máximo $maxNombre caracteres';
    if (!_caracteres.hasMatch(t)) return 'Usa solo letras, espacios, apóstrofo o guion';
    if (_letra.allMatches(t).length < 2) return 'El nombre debe tener al menos 2 letras';
    return null;
  }

  /// Quita espacios al inicio y al final y deja un solo espacio entre palabras.
  static String normalizar(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');
}

class PerfilPage extends ConsumerStatefulWidget {
  const PerfilPage({super.key});

  @override
  ConsumerState<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends ConsumerState<PerfilPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  DateTime? _nacimiento;
  int? _sexo; // 1 hombre, 0 mujer
  String? _errorFecha;
  String? _errorSexo;
  bool _cargando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  String get _fechaTexto {
    final f = _nacimiento;
    if (f == null) return '';
    return '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';
  }

  int _edad(DateTime n) {
    final h = DateTime.now();
    var e = h.year - n.year;
    if (h.month < n.month || (h.month == n.month && h.day < n.day)) e--;
    return e;
  }

  /// Solo se pueden elegir fechas de personas de 18 a 100 años.
  static DateTime get _fechaMinima {
    final h = DateTime.now();
    return DateTime(h.year - 101, h.month, h.day + 1); // cumple 101 mañana: aún tiene 100
  }

  static DateTime get _fechaMaxima {
    final h = DateTime.now();
    return DateTime(h.year - 18, h.month, h.day); // cumple 18 hoy
  }

  Future<void> _elegirFecha() async {
    final min = _fechaMinima;
    final max = _fechaMaxima;
    var inicial = _nacimiento ?? DateTime(max.year - 12, 1, 1);
    if (inicial.isBefore(min)) inicial = min;
    if (inicial.isAfter(max)) inicial = max;
    final f = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: min,
      lastDate: max,
      helpText: 'Fecha de nacimiento (18 a 100 años)',
    );
    if (f != null) {
      setState(() {
        _nacimiento = f;
        _errorFecha = null;
      });
    }
  }

  bool _validar() {
    final okNombre = _formKey.currentState!.validate();
    _errorFecha = null;
    _errorSexo = null;
    final n = _nacimiento;
    if (n == null) {
      _errorFecha = 'Elige tu fecha de nacimiento';
    } else {
      final e = _edad(n);
      if (e < 18 || e > 100) _errorFecha = 'La edad debe estar entre 18 y 100 años';
    }
    if (_sexo == null) _errorSexo = 'Selecciona una opción';
    setState(() {});
    return okNombre && _errorFecha == null && _errorSexo == null;
  }

  Future<void> _guardar() async {
    if (!_validar()) return;
    setState(() => _cargando = true);
    final ok = await ref
        .read(registroProvider.notifier)
        .crearPerfil(PerfilPageValidacion.normalizar(_nombre.text), _nacimiento!, _sexo!);
    if (!mounted) return;
    setState(() => _cargando = false);
    if (ok) Navigator.of(context).pushNamedAndRemoveUntil(Routes.cargando, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    const colorError = AppColors.elevado;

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
                      style: TextStyle(color: AppColors.carbon.withValues(alpha: 0.7))),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                        color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(28)),
                    child: Form(
                      key: _formKey,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        TextFormField(
                          controller: _nombre,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          // Valida mientras escribe, después de la primera interacción.
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          maxLength: PerfilPageValidacion.maxNombre, // corta también lo pegado
                          decoration: AppTheme.campo(label: 'Nombre', icono: Icons.person_outline)
                              .copyWith(counterText: '', errorMaxLines: 2),
                          validator: PerfilPageValidacion.nombre,
                        ),
                        const SizedBox(height: 18),
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _elegirFecha,
                          child: InputDecorator(
                            decoration: AppTheme.campo(
                                label: 'Fecha de nacimiento',
                                icono: Icons.cake_outlined,
                                error: _errorFecha),
                            child: Text(
                              _nacimiento == null ? 'Toca para elegir' : _fechaTexto,
                              style: TextStyle(
                                  fontSize: 16,
                                  color: _nacimiento == null
                                      ? AppColors.carbon.withValues(alpha: 0.45)
                                      : AppColors.carbon),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text('Sexo', style: TextStyle(color: AppColors.carbon.withValues(alpha: 0.7))),
                        const SizedBox(height: 8),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                                child: _OpcionSexo(
                                    icono: Icons.female,
                                    texto: 'Mujer',
                                    activo: _sexo == 0,
                                    onTap: () => setState(() {
                                          _sexo = 0;
                                          _errorSexo = null;
                                        }))),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _OpcionSexo(
                                    icono: Icons.male,
                                    texto: 'Hombre',
                                    activo: _sexo == 1,
                                    onTap: () => setState(() {
                                          _sexo = 1;
                                          _errorSexo = null;
                                        }))),
                          ]),
                          if (_errorSexo != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6, left: 12),
                              child: Text(_errorSexo!,
                                  style: const TextStyle(color: colorError, fontSize: 12)),
                            ),
                        ]),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _cargando ? null : _guardar,
                            child: _cargando
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5, color: Colors.white))
                                : const Text('Guardar y continuar'),
                          ),
                        ),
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
          color: activo ? AppColors.naranja : Colors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: activo ? AppColors.naranja : AppColors.carbon.withValues(alpha: 0.25)),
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


