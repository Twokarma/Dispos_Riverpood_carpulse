import 'package:flutter/material.dart' as flutter;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta del nuevo diseño: negro, amarillo y gris claro.
class AppColors {
  // Negros
  static const negro = Color(0xFF111111);
  static const negroClaro = Color(0xFF232323);

  // Amarillos
  static const amarillo = Color(0xFFFFE94A); // acento (botones, iconos, selección)
  static const panel = Color(0xFFF8EE8E); // fondo de pantallas/paneles amarillos
  static const tarjetaPanel = Color(0xFFFDF8CB); // tarjetas sobre el panel amarillo

  // Grises
  static const gris = Color(0xFFE3E3E3); // fondo de pantallas claras
  static const tarjeta = Color(0xFFF7F7F7); // tarjetas sobre fondo gris
  static const grisMedio = Color(0xFFCFCFCF);
  static const campo = Color(0xFFEDEDED); // relleno de campos y opciones

  static const textoClaro = Color(0xFFF4F4F4);

  // Categorías de riesgo
  static const bajo = Color(0xFF3FA34D);
  static const moderado = Color(0xFFF29A1F);
  static const elevado = Color(0xFFE5412D);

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
  /// Tipografía: Urbanist (geométrica y redondeada, muy cercana a la del diseño).
  /// Si no se puede cargar, se usa la fuente por defecto.
  static flutter.TextTheme _tipografia(flutter.TextTheme base) {
    try {
      final fontFamily = GoogleFonts.urbanist().fontFamily;
      return base.apply(fontFamily: fontFamily);
    } catch (_) {
      return base;
    }
  }

  static ThemeData _tema(Brightness b) {
    final oscuro = b == Brightness.dark;
    final base = ThemeData(useMaterial3: true, brightness: b);
    final texto = oscuro ? AppColors.textoClaro : AppColors.negro;
    // En fondos claros el botón principal es negro; en oscuros, amarillo.
    final fondoBoton = oscuro ? AppColors.amarillo : AppColors.negro;
    final textoBoton = oscuro ? AppColors.negro : Colors.white;
    return base.copyWith(
      scaffoldBackgroundColor: oscuro ? AppColors.negro : AppColors.gris,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.amarillo, brightness: b).copyWith(
        primary: fondoBoton,
        onPrimary: textoBoton,
        surface: oscuro ? AppColors.negro : AppColors.gris,
        onSurface: texto,
      ),
      textTheme: _tipografia(base.textTheme).apply(bodyColor: texto, displayColor: texto),
      progressIndicatorTheme: ProgressIndicatorThemeData(
          color: oscuro ? AppColors.amarillo : AppColors.negro),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: fondoBoton,
          foregroundColor: textoBoton,
          disabledBackgroundColor: fondoBoton.withOpacity(0.45),
          disabledForegroundColor: textoBoton.withOpacity(0.7),
          elevation: 0,
          minimumSize: const Size(64, 56),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: sufijo,
      errorText: error,
      prefixIcon: icono == null ? null : Icon(icono),
      filled: true,
      fillColor: AppColors.campo,
      floatingLabelStyle: const TextStyle(color: AppColors.negro, fontWeight: FontWeight.w700),
      border: borde(Colors.transparent),
      enabledBorder: borde(Colors.transparent),
      focusedBorder: borde(AppColors.negro, 2),
      errorBorder: borde(AppColors.elevado),
      focusedErrorBorder: borde(AppColors.elevado, 2),
    );
  }
}
