/// Un enlace de reporte compartido activo (sin el token, que solo llega al crearlo).
class ReporteModel {
  final String id;
  final String perfilId;
  final DateTime expiraEn;

  ReporteModel({required this.id, required this.perfilId, required this.expiraEn});

  bool get vigente => expiraEn.isAfter(DateTime.now());

  factory ReporteModel.fromJson(Map<String, dynamic> j) => ReporteModel(
        id: '${j['id']}',
        perfilId: '${j['perfil_id']}',
        expiraEn: DateTime.tryParse('${j['expira_en']}')?.toLocal() ?? DateTime.now(),
      );
}

/// Respuesta de crear un reporte. El [token] se muestra una sola vez.
class ReporteCreado {
  final String id;
  final String token;
  final DateTime expiraEn;

  ReporteCreado({required this.id, required this.token, required this.expiraEn});

  /// Enlace que abre el médico en su navegador: {base}/v1/reportes/publico/{token}.
  String enlace(String base) {
    final b = base.trim().replaceAll(RegExp(r'/+$'), '');
    return '$b/v1/reportes/publico/${Uri.encodeComponent(token)}';
  }

  /// true si [base] apunta a esta misma computadora o al emulador: el enlace
  /// no se podrá abrir desde el celular o la PC del médico.
  static bool esBaseLocal(String base) {
    final host = Uri.tryParse(base.trim())?.host ?? '';
    return host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2' || host.isEmpty;
  }

  factory ReporteCreado.fromJson(Map<String, dynamic> j) => ReporteCreado(
        id: '${j['id']}',
        token: '${j['token']}',
        expiraEn: DateTime.tryParse('${j['expira_en']}')?.toLocal() ?? DateTime.now(),
      );
}

/// Cuántas veces y cuándo se abrió un reporte compartido.
class AccesosReporte {
  final int vecesAbierto;
  final List<DateTime> accesos;

  AccesosReporte({required this.vecesAbierto, required this.accesos});

  factory AccesosReporte.fromJson(Map<String, dynamic> j) {
    final lista = ((j['accesos'] as List?) ?? [])
        .map((e) => DateTime.tryParse('$e')?.toLocal())
        .whereType<DateTime>()
        .toList();
    return AccesosReporte(
      vecesAbierto: (j['veces_abierto'] as num?)?.toInt() ?? lista.length,
      accesos: lista,
    );
  }
}

