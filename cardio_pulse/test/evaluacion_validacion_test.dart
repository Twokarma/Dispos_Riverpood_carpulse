import 'package:app_cardibascular/application/notifiers/registro_notifier.dart';
import 'package:app_cardibascular/data/models/registro_model.dart';
import 'package:app_cardibascular/presentation/screens/evaluacion_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Notifier falso: perfil fijo y guarda lo que se intentó evaluar (sin llamar a la API).
class _RegistroFalso extends RegistroNotifier {
  _RegistroFalso(this.nacimiento);
  final DateTime nacimiento;
  Map<String, dynamic>? enviado;

  @override
  RegistroState build() => RegistroState(
        perfil: PerfilActivo(id: 'p1', alias: 'Ana', nacimiento: nacimiento, sexo: 0),
      );

  @override
  Future<RegistroModel?> evaluar(Map<String, dynamic> datos) async {
    enviado = datos;
    return null; // null: la pantalla no navega
  }
}

void main() {
  late _RegistroFalso falso;

  Future<void> abrir(WidgetTester t, {DateTime? nacimiento}) async {
    falso = _RegistroFalso(nacimiento ?? DateTime(DateTime.now().year - 46, 1, 1));
    await t.pumpWidget(ProviderScope(
      overrides: [registroProvider.overrideWith(() => falso)],
      child: const MaterialApp(home: EvaluacionPage()),
    ));
    await t.pumpAndSettle();
  }

  Finder campo(int i) => find.byType(TextFormField).at(i); // 0 presión, 1 colesterol, 2 FC

  Future<void> tocar(WidgetTester t, String texto) async {
    await t.ensureVisible(find.text(texto));
    await t.pumpAndSettle();
    await t.tap(find.text(texto));
    await t.pumpAndSettle();
  }

  testWidgets('solo acepta dígitos y como máximo 3', (t) async {
    await abrir(t);
    await t.enterText(campo(0), '12a.5');
    expect(find.text('125'), findsOneWidget);
    await t.enterText(campo(1), '99999');
    expect(find.text('999'), findsOneWidget);
  });

  testWidgets('marca el rango mientras se escribe y lo quita al corregir', (t) async {
    await abrir(t);
    await t.enterText(campo(0), '50');
    await t.pump();
    expect(find.text('Debe estar entre 80 y 250 mmHg'), findsOneWidget);
    await t.enterText(campo(0), '120');
    await t.pump();
    expect(find.text('Debe estar entre 80 y 250 mmHg'), findsNothing);
  });

  testWidgets('al enviar vacío marca todos los errores y no envía', (t) async {
    await abrir(t);
    await tocar(t, 'Calcular riesgo');
    expect(find.text('Ingresa tu presión'), findsOneWidget);
    expect(find.text('Ingresa tu colesterol'), findsOneWidget);
    expect(find.text('Ingresa tu frecuencia máxima'), findsOneWidget);
    expect(find.text('Selecciona una opción'), findsNWidgets(3));
    expect(falso.enviado, isNull);
  });

  testWidgets('el error de una selección desaparece al elegir', (t) async {
    await abrir(t);
    await tocar(t, 'Calcular riesgo');
    expect(find.text('Selecciona una opción'), findsNWidgets(3));
    await tocar(t, 'Sin dolor');
    expect(find.text('Selecciona una opción'), findsNWidgets(2));
  });

  testWidgets('avisa (sin bloquear) si la FC máxima es alta para la edad', (t) async {
    await abrir(t); // 46 años: esperada ~174 lpm
    await t.enterText(campo(2), '210');
    await t.pump();
    expect(find.textContaining('Atención'), findsOneWidget);
    await t.enterText(campo(2), '160');
    await t.pump();
    expect(find.textContaining('Atención'), findsNothing);
  });

  testWidgets('con todo válido envía los datos correctos', (t) async {
    await abrir(t);
    await tocar(t, 'Angina atípica');
    await t.enterText(campo(0), '130');
    await t.enterText(campo(1), '240');
    await t.enterText(campo(2), '150');
    await tocar(t, 'Sí, mayor a 120');
    await tocar(t, 'No');
    await tocar(t, 'Calcular riesgo');
    expect(falso.enviado, {
      'age': 46,
      'sex': 0,
      'cp': 1,
      'trestbps': 130,
      'chol': 240,
      'fbs': 1,
      'thalach': 150,
      'exang': 0,
    });
  });

  testWidgets('perfil con edad fuera de rango no permite enviar', (t) async {
    await abrir(t, nacimiento: DateTime(DateTime.now().year - 101, 1, 1));
    expect(find.textContaining('No podemos calcular el riesgo'), findsOneWidget);
    await tocar(t, 'Calcular riesgo');
    expect(falso.enviado, isNull);
  });
}
