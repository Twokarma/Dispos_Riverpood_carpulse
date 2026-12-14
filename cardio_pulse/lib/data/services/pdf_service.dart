import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/registro_model.dart';

/// Genera el PDF con los registros de chequeos del usuario.
class PdfService {
  static String _fecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _v(Object? x) => x == null ? '-' : '$x';
  static String _sn(int? x) => x == null ? '-' : (x == 1 ? 'Sí' : 'No');

  static pw.Widget _celda(String t, {bool encabezado = false}) => pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Text(t,
            style: pw.TextStyle(
                fontSize: 9,
                fontWeight: encabezado ? pw.FontWeight.bold : pw.FontWeight.normal)),
      );

  static Future<Uint8List> generar({
    required String alias,
    required int? edad,
    required String sexo,
    required List<RegistroModel> registros,
  }) async {
    final doc = pw.Document();
    final lista = [...registros]..sort((a, b) => b.fecha.compareTo(a.fecha));
    const encabezados = [
      'Fecha',
      'Riesgo',
      'Categoría',
      'Presión (mmHg)',
      'Colesterol (mg/dL)',
      'FC máx. (lpm)',
      'Glucosa mayor a 120',
      'Angina ejercicio',
      'Dolor torácico',
    ];

    final tabla = pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blue50),
          children: [for (final h in encabezados) _celda(h, encabezado: true)],
        ),
        for (final r in lista)
          pw.TableRow(children: [
            _celda(_fecha(r.fecha)),
            _celda('${r.porcentaje}%'),
            _celda(r.categoria.isEmpty ? '-' : r.categoria),
            _celda(_v(r.trestbps)),
            _celda(_v(r.chol)),
            _celda(_v(r.thalach)),
            _celda(_sn(r.fbs)),
            _celda(_sn(r.exang)),
            _celda(_v(r.cp)),
          ]),
      ],
    );

    final ultimo = lista.first;

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      ),
      build: (ctx) => [
        pw.Text('CardioPulse - Registros de chequeos',
            style: pw.TextStyle(
                fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
        pw.SizedBox(height: 8),
        pw.Text('Nombre: ${alias.isEmpty ? '-' : alias}     Edad: ${_v(edad)}     Sexo: ${sexo.isEmpty ? '-' : sexo}',
            style: const pw.TextStyle(fontSize: 11)),
        pw.Text('Generado el ${_fecha(DateTime.now())}     Total de registros: ${lista.length}',
            style: const pw.TextStyle(fontSize: 11)),
        pw.SizedBox(height: 14),
        tabla,
        if (ultimo.factores.isNotEmpty) ...[
          pw.SizedBox(height: 16),
          pw.Text('Factores del chequeo más reciente',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          for (final f in ultimo.factores)
            pw.Text('- ${f.etiqueta}: ${f.aumenta ? 'aumenta' : 'disminuye'} el riesgo',
                style: const pw.TextStyle(fontSize: 10)),
        ],
        pw.SizedBox(height: 16),
        pw.Text(
            'Herramienta educativa y preventiva. No sustituye el diagnóstico de un cardiólogo.',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
      ],
    ));

    return doc.save();
  }
}

