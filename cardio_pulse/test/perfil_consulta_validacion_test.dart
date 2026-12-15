import 'package:app_cardibascular/presentation/screens/consulta_page.dart';
import 'package:app_cardibascular/presentation/screens/perfil_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

String? nombre(String v) => PerfilPageValidacion.nombre(v);

void main() {
  group('Perfil: nombre', () {
    test('obligatorio', () {
      expect(nombre(''), 'Escribe tu nombre');
      expect(nombre('    '), 'Escribe tu nombre');
    });

    test('acepta nombres reales con tildes, ñ, apóstrofo y guion', () {
      expect(nombre('María José'), isNull);
      expect(nombre('Íñigo Peña'), isNull);
      expect(nombre("D'Angelo"), isNull);
      expect(nombre('Ana-Lucía'), isNull);
    });

    test('rechaza números y signos', () {
      expect(nombre('12345'), isNotNull);
      expect(nombre('@@'), isNotNull);
      expect(nombre('Ana2'), isNotNull);
    });

    test('exige al menos 2 letras', () {
      expect(nombre('A'), 'El nombre debe tener al menos 2 letras');
      expect(nombre("A'"), 'El nombre debe tener al menos 2 letras');
    });

    test('no pasa de 100 caracteres', () {
      expect(nombre('a' * 100), isNull);
      expect(nombre('a' * 101), 'Máximo 100 caracteres');
    });

    test('normaliza espacios', () {
      expect(PerfilPageValidacion.normalizar('  Ana    María  '), 'Ana María');
    });
  });

  group('Consulta', () {
    String? motivo(String v) => ConsultaPageValidacion.motivo(v);
    String? profesional(String v) => ConsultaPageValidacion.profesional(v);

    test('motivo obligatorio y con texto', () {
      expect(motivo(''), 'Indica el motivo de la consulta');
      expect(motivo('   '), 'Indica el motivo de la consulta');
      expect(motivo('ab'), 'Escribe un motivo más descriptivo');
      expect(motivo('1234'), isNotNull);
      expect(motivo('Control de rutina'), isNull);
      expect(motivo('a' * 301), 'Máximo 300 caracteres');
    });

    test('profesional opcional pero válido si se escribe', () {
      expect(profesional(''), isNull);
      expect(profesional('   '), isNull);
      expect(profesional('...'), isNotNull);
      expect(profesional('Dra. Ana Pérez (Cardiología)'), isNull);
      expect(profesional('a' * 201), 'Máximo 200 caracteres');
    });
  });

  testWidgets('Perfil: al guardar vacío marca nombre, fecha y sexo a la vez', (t) async {
    await t.pumpWidget(const ProviderScope(child: MaterialApp(home: PerfilPage())));
    await t.ensureVisible(find.text('Guardar y continuar'));
    await t.tap(find.text('Guardar y continuar'));
    await t.pump();
    expect(find.text('Escribe tu nombre'), findsOneWidget);
    expect(find.text('Elige tu fecha de nacimiento'), findsOneWidget);
    expect(find.text('Selecciona una opción'), findsOneWidget);
  });

  testWidgets('Perfil: el nombre se valida mientras se escribe', (t) async {
    await t.pumpWidget(const ProviderScope(child: MaterialApp(home: PerfilPage())));
    await t.enterText(find.byType(TextFormField), '123');
    await t.pump();
    expect(find.text('Usa solo letras, espacios, apóstrofo o guion'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Ana');
    await t.pump();
    expect(find.text('Usa solo letras, espacios, apóstrofo o guion'), findsNothing);
  });
}
