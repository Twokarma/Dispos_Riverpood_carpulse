import 'package:flutter/material.dart' as flutter;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta tomada de la imagen de referencia: naranja, carbón y crema.
class AppColors {
  static const naranja = Color(0xFFEE6B3C);
  static const carbon = Color(0xFF272723);
  static const carbonClaro = Color(0xFF34342F);
  static const crema = Color(0xFFE6E8CB);
  static const cremaClaro = Color(0xFFFBF9DC);
  static const salvia = Color(0xFFC8CBB0);
  static const salviaClaro = Color(0xFFDADCC2);
  static const textoClaro = Color(0xFFF3F1D5);
    // Tonos de la barra y botones oscuros
  static const negro = Color(0xFF151513);
  static const negroClaro = Color(0xFF1F1F1C);
  static const amarillo = Color(0xFFF2C94C);
  static const grisMedio = Color(0xFF8A8A80);
  

    static const panel = salvia;
  static const tarjetaPanel = cremaClaro;
  static const tarjeta = salviaClaro;

  // Categorías de riesgo
  static const bajo = Color(0xFF6E9B4B);
  static const moderado = Color(0xFFE8A93A);
  static const elevado = Color(0xFFD2452F);

  static Color categoria(String c) {
    switch (c.toLowerCase()) {
      case 'bajo':
        return bajo;
      case 'moderado':
        return moderado;
      case 'elevado':
        return elevado;
      default:
        return Colors.grey;
    }
  }
}

/// Formato de fechas en español.
class Fmt {
  static const _meses = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];
  static const _dias = [
    'lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo',
  ];

  static String mesCorto(int m) => _meses[m - 1].substring(0, 3).toUpperCase();
  static String fechaCorta(DateTime d) => '${d.day} ${mesCorto(d.month)}';
  static String fechaLarga(DateTime d) => '${d.day} de ${_meses[d.month - 1]} de ${d.year}';

  static String fechaHoy() {
    final d = DateTime.now();
    final dia = _dias[d.weekday - 1];
    return '${dia[0].toUpperCase()}${dia.substring(1)}, ${d.day} ${_meses[d.month - 1].substring(0, 3)}';
  }
}

class AppTheme {
  /// Tipografía: Bricolage Grotesque (grotesca geométrica, parecida a la de la referencia).
  /// Si no se puede cargar, se usa la fuente por defecto.
  static flutter.TextTheme _tipografia(flutter.TextTheme base) {
  try {
    final fontFamily = GoogleFonts.bricolageGrotesque().fontFamily;

    return base.apply(
      fontFamily: fontFamily,
    );
  } catch (_) {
    return base;
  }
}

  static ThemeData _tema(Brightness b) {
    final oscuro = b == Brightness.dark;
    final base = ThemeData(useMaterial3: true, brightness: b);
    final texto = oscuro ? AppColors.textoClaro : AppColors.carbon;
    return base.copyWith(
      scaffoldBackgroundColor: oscuro ? AppColors.carbon : AppColors.crema,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.naranja, brightness: b).copyWith(
        primary: AppColors.naranja,
        onPrimary: Colors.white,
        surface: oscuro ? AppColors.carbon : AppColors.crema,
        onSurface: texto,
      ),
      textTheme: _tipografia(base.textTheme).apply(bodyColor: texto, displayColor: texto),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.naranja,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  static ThemeData claro() => _tema(Brightness.light);
  static ThemeData oscuro() => _tema(Brightness.dark);

  /// Decoración común para los campos de texto.
  static InputDecoration campo({
    String? label,
    String? hint,
    String? sufijo,
    IconData? icono,
    String? error,
  }) {
    OutlineInputBorder borde(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: sufijo,
      errorText: error,
      prefixIcon: icono == null ? null : Icon(icono),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.6),
      border: borde(AppColors.carbon.withValues(alpha: 0.25)),
      enabledBorder: borde(AppColors.carbon.withValues(alpha: 0.25)),
      focusedBorder: borde(AppColors.naranja, 2),
      errorBorder: borde(AppColors.elevado),
      focusedErrorBorder: borde(AppColors.elevado, 2),
    );
  }
}

