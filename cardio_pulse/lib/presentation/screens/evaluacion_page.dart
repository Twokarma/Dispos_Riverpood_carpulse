import 'package:app_cardibascular/application/notifiers/registro_notifier.dart';
import 'package:app_cardibascular/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/encabezado.dart';

/// Rango aceptado por la API (api/app/schemas/patient.py). Deben coincidir.
class _Rango {
  final int min;
  final int max;
  final String unidad;
  const _Rango(this.min, this.max, this.unidad);

  bool contiene(int v) => v >= min && v <= max;
}

const _rangoPresion = _Rango(80, 250, 'mmHg');
const _rangoColesterol = _Rango(100, 600, 'mg/dL');
const _rangoFrecuencia = _Rango(60, 220, 'lpm');
const _edadMin = 18;
const _edadMax = 100;

/// Tipos de dolor torácico (codificación 0..3 del dataset de entrenamiento, Kaggle heart.csv).
/// En ese dataset 0 equivale a "asintomático" del UCI original: es el valor con mayor
/// riesgo según el modelo (comprobado con /v1/predict). Si cambia el modelo, revisar este mapa.
const _tiposDolor = {
  0: ('Sin dolor', 'No tienes dolor en el pecho (asintomático).'),
  1: ('Angina atípica', 'Dolor en el pecho que no sigue el patrón típico de la angina.'),
  2: ('Dolor no anginoso', 'Dolor en el pecho que no parece venir del corazón.'),
  3: ('Angina típica', 'Opresión en el pecho al hacer esfuerzo que se alivia con reposo.'),
};

class EvaluacionPage extends ConsumerStatefulWidget {
  const EvaluacionPage({super.key});

  @override
  ConsumerState<EvaluacionPage> createState() => _EvaluacionPageState();
}

class _EvaluacionPageState extends ConsumerState<EvaluacionPage> {
  final _formKey = GlobalKey<FormState>();

  final _presion = TextEditingController();
  final _colesterol = TextEditingController();
  final _frecuencia = TextEditingController();

  final _focoPresion = FocusNode();
  final _focoColesterol = FocusNode();
  final _focoFrecuencia = FocusNode();

  // Claves de cada tarjeta para llevar la vista al primer campo con error.
  final _clavePresion = GlobalKey();
  final _claveColesterol = GlobalKey();
  final _claveFrecuencia = GlobalKey();
  final _claveDolor = GlobalKey();
  final _claveGlucosa = GlobalKey();
  final _claveAngina = GlobalKey();

  // Selecciones: null = el usuario aún no eligió (no se asumen valores clínicos).
  int? _cp; // 0..3
  bool? _glucosaAlta; // fbs
  bool? _anginaEjercicio; // exang

  /// Se activa al intentar enviar: desde ahí se muestran los errores de las selecciones.
  bool _intentoEnvio = false;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    // Recalcula el estado del botón con cada tecla.
    for (final c in [_presion, _colesterol, _frecuencia]) {
      c.addListener(_refrescar);
    }
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [_presion, _colesterol, _frecuencia]) {
      c.removeListener(_refrescar);
      c.dispose();
    }
    _focoPresion.dispose();
    _focoColesterol.dispose();
    _focoFrecuencia.dispose();
    super.dispose();
  }

  // ---------- validación

  static int? _leer(TextEditingController c) => int.tryParse(c.text.trim());

  /// Validador de un campo numérico: obligatorio y dentro del rango.
  static FormFieldValidator<String> _validador(String nombre, _Rango r) => (v) {
        final texto = v?.trim() ?? '';
        if (texto.isEmpty) return 'Ingresa $nombre';
        final n = int.tryParse(texto);
        if (n == null) return 'Escribe solo números';
        if (!r.contiene(n)) return 'Debe estar entre ${r.min} y ${r.max} ${r.unidad}';
        return null;
      };

  final _validarPresion = _validador('tu presión', _rangoPresion);
  final _validarColesterol = _validador('tu colesterol', _rangoColesterol);
  final _validarFrecuencia = _validador('tu frecuencia máxima', _rangoFrecuencia);

  bool _edadValida(int? edad) => edad != null && edad >= _edadMin && edad <= _edadMax;

  /// true si todo el formulario está listo para enviarse.
  bool _formularioValido(int? edad, int? sexo) =>
      _edadValida(edad) &&
      sexo != null &&
      _validarPresion(_presion.text) == null &&
      _validarColesterol(_colesterol.text) == null &&
      _validarFrecuencia(_frecuencia.text) == null &&
      _cp != null &&
      _glucosaAlta != null &&
      _anginaEjercicio != null;

  /// Aviso (no bloquea): frecuencia muy por encima de la máxima esperada para la edad.
  String? _avisoFrecuencia(int? edad) {
    final f = _leer(_frecuencia);
    if (edad == null || f == null || !_rangoFrecuencia.contiene(f)) return null;
    final esperada = 220 - edad;
    if (f <= esperada + 20) return null;
    return 'Atención: es más alta de lo esperado para tu edad (aprox. $esperada lpm). Revisa el dato.';
  }

  /// Marca todos los errores a la vez y lleva la vista al primero.
  void _mostrarErrores(int? edad, int? sexo) {
    setState(() => _intentoEnvio = true);
    _formKey.currentState!.validate();

    if (!_edadValida(edad) || sexo == null) {
      avisar('Perfil incompleto',
          'Tu perfil debe tener sexo y una edad entre $_edadMin y $_edadMax años.');
      return;
    }

    // Orden en pantalla: el primer campo inválido recibe la atención.
    final pendientes = <(bool, GlobalKey, FocusNode?)>[
      (_cp == null, _claveDolor, null),
      (_validarPresion(_presion.text) != null, _clavePresion, _focoPresion),
      (_validarColesterol(_colesterol.text) != null, _claveColesterol, _focoColesterol),
      (_validarFrecuencia(_frecuencia.text) != null, _claveFrecuencia, _focoFrecuencia),
      (_glucosaAlta == null, _claveGlucosa, null),
      (_anginaEjercicio == null, _claveAngina, null),
    ];
    for (final (invalido, clave, foco) in pendientes) {
      if (!invalido) continue;
      final ctx = clave.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 300), alignment: 0.1);
      }
      if (foco != null) {
        foco.requestFocus();
      } else {
        FocusScope.of(context).unfocus();
      }
      break;
    }
  }

  // ---------- envío

  Future<void> _enviar() async {
    final perfil = ref.read(registroProvider).perfil;
    final edad = perfil?.edad;
    final sexo = perfil?.sexo;
    if (!_formularioValido(edad, sexo)) {
      _mostrarErrores(edad, sexo);
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() => _enviando = true);
    final r = await ref.read(registroProvider.notifier).evaluar({
      'age': edad,
      'sex': sexo,
      'cp': _cp,
      'trestbps': _leer(_presion),
      'chol': _leer(_colesterol),
      'fbs': _glucosaAlta! ? 1 : 0,
      'thalach': _leer(_frecuencia),
      'exang': _anginaEjercicio! ? 1 : 0,
    });
    if (!mounted) return;
    setState(() => _enviando = false);
    if (r != null) Navigator.of(context).pushReplacementNamed(Routes.resultado);
  }

  // ---------- widgets

  Widget _numero({
    required TextEditingController controller,
    required FocusNode foco,
    required FormFieldValidator<String> validador,
    required String hint,
    required String sufijo,
    FocusNode? siguiente,
    String? aviso,
  }) =>
      TextFormField(
        controller: controller,
        focusNode: foco,
        validator: validador,
        // Valida mientras escribe, después de la primera interacción con el campo.
        autovalidateMode: AutovalidateMode.onUserInteraction,
        keyboardType: TextInputType.number,
        textInputAction: siguiente == null ? TextInputAction.done : TextInputAction.next,
        onFieldSubmitted: (_) =>
            siguiente == null ? foco.unfocus() : siguiente.requestFocus(),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: AppTheme.campo(hint: hint, sufijo: sufijo).copyWith(
          helperText: aviso,
          helperMaxLines: 2,
          // Texto oscuro: el amarillo de "moderado" no se lee sobre la tarjeta crema.
          helperStyle: const TextStyle(
              color: AppColors.carbon, fontSize: 12, fontWeight: FontWeight.w600),
          errorMaxLines: 2,
        ),
      );

  Widget _errorSeleccion(bool mostrar) => mostrar
      ? const Padding(
          padding: EdgeInsets.only(top: 8, left: 4),
          child: Text('Selecciona una opción',
              style: TextStyle(color: AppColors.elevado, fontSize: 12)),
        )
      : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final perfil = ref.watch(registroProvider).perfil;
    final edad = perfil?.edad;
    final sexo = perfil?.sexo;
    final perfilOk = _edadValida(edad) && sexo != null;
    final listo = _formularioValido(edad, sexo);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            const Encabezado(
                titulo: 'Nuevo chequeo',
                subtitulo: 'Completa estos datos para calcular tu riesgo:'),
            Expanded(
              // SingleChildScrollView (no ListView) para que todos los campos existan
              // siempre: así el Form los valida aunque estén fuera de pantalla.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _formKey,
                  child: Column(children: [
                    // Edad y sexo vienen del perfil.
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: perfilOk
                              ? AppColors.salvia
                              : AppColors.elevado.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        Icon(perfilOk ? Icons.info_outline : Icons.error_outline,
                            color: perfilOk ? AppColors.carbon : AppColors.elevado),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              perfilOk
                                  ? 'Usaremos tu edad ($edad años) y tu sexo '
                                      '(${perfil!.sexoTexto}) de tu perfil. Solo completa estos datos.'
                                  : 'No podemos calcular el riesgo: tu perfil debe tener sexo y una '
                                      'edad entre $_edadMin y $_edadMax años'
                                      '${edad == null ? '' : ' (hoy figura $edad)'}.',
                              style: const TextStyle(fontSize: 13, color: AppColors.carbon)),
                        ),
                      ]),
                    ),
                    _Campo(
                      key: _claveDolor,
                      icono: Icons.monitor_heart_outlined,
                      titulo: 'Dolor torácico',
                      descripcion: 'Elige el tipo de dolor en el pecho que mejor te describe, '
                          'según la valoración de tu médico.',
                      hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final e in _tiposDolor.entries)
                          _OpcionDolor(
                            valor: e.key,
                            titulo: e.value.$1,
                            detalle: e.value.$2,
                            activo: _cp == e.key,
                            onTap: () => setState(() => _cp = e.key),
                          ),
                        _errorSeleccion(_intentoEnvio && _cp == null),
                      ]),
                    ),
                    _Campo(
                      key: _clavePresion,
                      icono: Icons.speed,
                      titulo: 'Presión arterial en reposo',
                      descripcion: 'El número mayor de tu presión, medido en reposo. '
                          'Entre ${_rangoPresion.min} y ${_rangoPresion.max}.',
                      hijo: _numero(
                        controller: _presion,
                        foco: _focoPresion,
                        siguiente: _focoColesterol,
                        validador: _validarPresion,
                        hint: 'Ej. 120',
                        sufijo: _rangoPresion.unidad,
                      ),
                    ),
                    _Campo(
                      key: _claveColesterol,
                      icono: Icons.bloodtype_outlined,
                      titulo: 'Colesterol total',
                      descripcion: 'Colesterol total en sangre, de un examen de laboratorio. '
                          'Entre ${_rangoColesterol.min} y ${_rangoColesterol.max}.',
                      hijo: _numero(
                        controller: _colesterol,
                        foco: _focoColesterol,
                        siguiente: _focoFrecuencia,
                        validador: _validarColesterol,
                        hint: 'Ej. 200',
                        sufijo: _rangoColesterol.unidad,
                      ),
                    ),
                    _Campo(
                      key: _claveFrecuencia,
                      icono: Icons.favorite_border,
                      titulo: 'Frecuencia cardíaca máxima',
                      descripcion: 'El pulso más alto que alcanzaste al hacer ejercicio o una '
                          'prueba de esfuerzo. Entre ${_rangoFrecuencia.min} y ${_rangoFrecuencia.max}.',
                      hijo: _numero(
                        controller: _frecuencia,
                        foco: _focoFrecuencia,
                        validador: _validarFrecuencia,
                        hint: 'Ej. 150',
                        sufijo: _rangoFrecuencia.unidad,
                        aviso: _avisoFrecuencia(edad),
                      ),
                    ),
                    _Campo(
                      key: _claveGlucosa,
                      icono: Icons.water_drop_outlined,
                      titulo: 'Glucosa en ayunas',
                      descripcion: '¿Tu glucosa en ayunas supera los 120 mg/dL?',
                      hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _SiNo(
                          valor: _glucosaAlta,
                          si: 'Sí, mayor a 120',
                          no: 'No, 120 o menos',
                          onCambio: (v) => setState(() => _glucosaAlta = v),
                        ),
                        _errorSeleccion(_intentoEnvio && _glucosaAlta == null),
                      ]),
                    ),
                    _Campo(
                      key: _claveAngina,
                      icono: Icons.directions_run,
                      titulo: 'Angina por ejercicio',
                      descripcion:
                          '¿Sientes dolor u opresión en el pecho cuando haces ejercicio?',
                      hijo: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _SiNo(
                          valor: _anginaEjercicio,
                          si: 'Sí, la he sentido',
                          no: 'No',
                          onCambio: (v) => setState(() => _anginaEjercicio = v),
                        ),
                        _errorSeleccion(_intentoEnvio && _anginaEjercicio == null),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        // Siempre se puede tocar (salvo enviando): si falta algo, marca
                        // todos los errores. Se ve atenuado hasta que el formulario es válido.
                        onPressed: _enviando ? null : _enviar,
                        style: listo
                            ? null
                            : ElevatedButton.styleFrom(
                                backgroundColor: AppColors.carbon.withValues(alpha: 0.25),
                                foregroundColor: AppColors.carbon.withValues(alpha: 0.7),
                                elevation: 0,
                              ),
                        child: _enviando
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white))
                            : const Text('Calcular riesgo'),
                      ),
                    ),
                    if (!listo && !_enviando)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Completa todos los datos para calcular tu riesgo.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12, color: AppColors.carbon.withValues(alpha: 0.6))),
                      ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Tarjeta con padding: icono + título, descripción corta y el campo.
class _Campo extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String descripcion;
  final Widget hijo;
  const _Campo(
      {super.key,
      required this.icono,
      required this.titulo,
      required this.descripcion,
      required this.hijo});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.cremaClaro, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: AppColors.carbon, borderRadius: BorderRadius.circular(12)),
            child: Icon(icono, size: 20, color: AppColors.naranja),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(titulo,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.carbon))),
        ]),
        const SizedBox(height: 10),
        Text(descripcion,
            style: TextStyle(fontSize: 13, color: AppColors.carbon.withValues(alpha: 0.65))),
        const SizedBox(height: 14),
        hijo,
      ]),
    );
  }
}

/// Una opción de dolor torácico: número, nombre y explicación.
class _OpcionDolor extends StatelessWidget {
  final int valor;
  final String titulo;
  final String detalle;
  final bool activo;
  final VoidCallback onTap;
  const _OpcionDolor({
    required this.valor,
    required this.titulo,
    required this.detalle,
    required this.activo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: activo,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: activo ? AppColors.naranja : Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: activo ? AppColors.naranja : AppColors.carbon.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              Text('$valor',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: activo ? Colors.white : AppColors.carbon)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titulo,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: activo ? Colors.white : AppColors.carbon)),
                  Text(detalle,
                      style: TextStyle(
                          fontSize: 12,
                          color: activo
                              ? Colors.white.withValues(alpha: 0.9)
                              : AppColors.carbon.withValues(alpha: 0.65))),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Dos botones Sí / No sin valor por defecto: el usuario debe elegir uno.
class _SiNo extends StatelessWidget {
  final bool? valor;
  final String si;
  final String no;
  final ValueChanged<bool> onCambio;
  const _SiNo({required this.valor, required this.si, required this.no, required this.onCambio});

  Widget _boton(String texto, bool opcion) {
    final activo = valor == opcion;
    return Expanded(
      child: Semantics(
        button: true,
        selected: activo,
        child: GestureDetector(
          onTap: () => onCambio(opcion),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: activo ? AppColors.naranja : Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: activo ? AppColors.naranja : AppColors.carbon.withValues(alpha: 0.2)),
            ),
            child: Text(texto,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: activo ? Colors.white : AppColors.carbon)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      _boton(si, true),
      const SizedBox(width: 8),
      _boton(no, false),
    ]);
  }
}
