import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Efecto "shimmer": un brillo que recorre a sus hijos (cajas blancas).
/// Los colores dependen del tema (oscuro/claro) o se pasan a mano.
class Shimmer extends StatefulWidget {
  final Widget child;
  final Color? base;
  final Color? brillo;
  const Shimmer({super.key, required this.child, this.base, this.brillo});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final base = widget.base ?? (oscuro ? AppColors.negroClaro : AppColors.grisMedio);
    final brillo = widget.brillo ?? (oscuro ? const Color(0xFF3A3A3A) : AppColors.tarjeta);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment(-1.5 + 3 * _c.value, -0.3),
          end: Alignment(-0.5 + 3 * _c.value, 0.3),
          colors: [base, brillo, base],
          stops: const [0.1, 0.5, 0.9],
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

/// Colores del shimmer cuando va sobre el panel color salvia.
const _baseSalvia = Color(0xFFE6DB6B);
const _brilloSalvia = Color(0xFFFFF7B8);

/// Caja de relleno. Debe ir dentro de un [Shimmer].
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, this.width, this.height = 16, this.radius = 8});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(radius)),
      );
}

/// Una fila de lista falsa: círculo + dos líneas.
class SkeletonFila extends StatelessWidget {
  const SkeletonFila({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          SkeletonBox(width: 44, height: 44, radius: 22),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SkeletonBox(height: 14),
              SizedBox(height: 8),
              SkeletonBox(width: 120, height: 12),
            ]),
          ),
        ]),
      );
}

class SkeletonLista extends StatelessWidget {
  final int items;
  final bool sobreSalvia;
  const SkeletonLista({super.key, this.items = 5, this.sobreSalvia = false});

  @override
  Widget build(BuildContext context) => Shimmer(
        base: sobreSalvia ? _baseSalvia : null,
        brillo: sobreSalvia ? _brilloSalvia : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(children: [for (var i = 0; i < items; i++) const SkeletonFila()]),
        ),
      );
}

class SkeletonTarjeta extends StatelessWidget {
  final double height;
  final bool sobreSalvia;
  const SkeletonTarjeta({super.key, this.height = 200, this.sobreSalvia = false});

  @override
  Widget build(BuildContext context) => Shimmer(
        base: sobreSalvia ? _baseSalvia : null,
        brillo: sobreSalvia ? _brilloSalvia : null,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SkeletonBox(height: height, radius: 22),
        ),
      );
}

/// Forma del esqueleto según la pantalla que se está abriendo.
enum SkeletonTipo { lista, formulario, graficas, resultado, inicio }

/// Pantalla completa de carga (transición entre pantallas).
/// Inicio y gráficas son oscuras; chequeo y resultado, claras.
class PantallaSkeleton extends StatelessWidget {
  final SkeletonTipo tipo;
  const PantallaSkeleton({super.key, this.tipo = SkeletonTipo.lista});

  bool get _oscuro => tipo == SkeletonTipo.lista || tipo == SkeletonTipo.graficas;

  static const _encabezado = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SkeletonBox(width: 200, height: 34, radius: 10),
    SizedBox(height: 10),
    SkeletonBox(width: 260, height: 14),
    SizedBox(height: 22),
  ]);

  Widget _cuerpo() {
    switch (tipo) {
      case SkeletonTipo.formulario:
        return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _encabezado,
          SkeletonBox(height: 60, radius: 16),
          _Gap(),
          SkeletonBox(height: 120, radius: 22),
          _Gap(),
          SkeletonBox(height: 120, radius: 22),
          _Gap(),
          SkeletonBox(height: 120, radius: 22),
          _Gap(),
          SkeletonBox(height: 52, radius: 16),
        ]);
      case SkeletonTipo.graficas:
        return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _encabezado,
          SkeletonBox(height: 44, radius: 22),
          _Gap(),
          SkeletonBox(height: 250, radius: 22),
          _Gap(),
          SkeletonBox(height: 270, radius: 22),
        ]);
      case SkeletonTipo.resultado:
        return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _encabezado,
          Center(child: SkeletonBox(width: 180, height: 180, radius: 90)),
          _Gap(),
          Center(child: SkeletonBox(width: 110, height: 32, radius: 16)),
          SizedBox(height: 22),
          SkeletonFila(),
          SkeletonFila(),
          SkeletonFila(),
        ]);
      case SkeletonTipo.lista:
      case SkeletonTipo.inicio:
        return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _encabezado,
          Row(children: [
            Expanded(child: SkeletonBox(height: 84, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: SkeletonBox(height: 84, radius: 18)),
            SizedBox(width: 10),
            Expanded(child: SkeletonBox(height: 84, radius: 18)),
          ]),
          SizedBox(height: 24),
          SkeletonFila(),
          SkeletonFila(),
          SkeletonFila(),
          SkeletonFila(),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amarillo = tipo == SkeletonTipo.inicio;
    return Theme(
      data: _oscuro ? AppTheme.oscuro() : AppTheme.claro(),
      child: Scaffold(
        backgroundColor: amarillo ? AppColors.panel : null,
        body: SafeArea(
          child: Shimmer(
            base: amarillo ? _baseSalvia : null,
            brillo: amarillo ? _brilloSalvia : null,
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: _cuerpo(),
            ),
          ),
        ),
      ),
    );
  }
}

class _Gap extends StatelessWidget {
  const _Gap();
  @override
  Widget build(BuildContext context) => const SizedBox(height: 14);
}

/// Envuelve una pantalla: al abrirse muestra el skeleton un instante y luego
/// lo desvanece. La pantalla real se construye debajo desde el primer momento.
class ConSkeleton extends StatefulWidget {
  final Widget child;
  final SkeletonTipo tipo;
  final Duration minimo;
  const ConSkeleton({
    super.key,
    required this.child,
    this.tipo = SkeletonTipo.lista,
    this.minimo = const Duration(milliseconds: 450),
  });

  @override
  State<ConSkeleton> createState() => _ConSkeletonState();
}

class _ConSkeletonState extends State<ConSkeleton> {
  bool _visible = true;
  bool _quitar = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.minimo, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      widget.child,
      if (!_quitar)
        IgnorePointer(
          ignoring: !_visible,
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            onEnd: () {
              if (!_visible && mounted) setState(() => _quitar = true);
            },
            child: PantallaSkeleton(tipo: widget.tipo),
          ),
        ),
    ]);
  }
}

