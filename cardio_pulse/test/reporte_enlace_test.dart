import 'package:app_cardibascular/data/models/reporte_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final reporte = ReporteCreado(id: 'r1', token: 'abc-123_XYZ', expiraEn: DateTime(2026, 12, 22));

  test('arma el enlace público con la base y el token', () {
    expect(reporte.enlace('http://192.168.0.173:8000'),
        'http://192.168.0.173:8000/v1/reportes/publico/abc-123_XYZ');
  });

  test('no duplica la barra si la base termina en /', () {
    expect(reporte.enlace('https://api.ejemplo.com/ '),
        'https://api.ejemplo.com/v1/reportes/publico/abc-123_XYZ');
  });

  test('detecta direcciones que solo funcionan en esta computadora', () {
    expect(ReporteCreado.esBaseLocal('http://10.0.2.2:8000'), isTrue);
    expect(ReporteCreado.esBaseLocal('http://127.0.0.1:8000'), isTrue);
    expect(ReporteCreado.esBaseLocal('http://localhost:8000'), isTrue);
    expect(ReporteCreado.esBaseLocal('http://192.168.0.173:8000'), isFalse);
    expect(ReporteCreado.esBaseLocal('https://api.ejemplo.com'), isFalse);
  });
}
