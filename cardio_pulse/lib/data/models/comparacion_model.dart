/// Un cambio de una variable clínica entre dos chequeos.
class CambioVariable {
  final String variable;
  final dynamic antes;
  final dynamic despues;

  CambioVariable({required this.variable, required this.antes, required this.despues});

  factory CambioVariable.fromJson(Map<String, dynamic> j) => CambioVariable(
        variable: '${j['variable']}',
        antes: j['antes'],
        despues: j['despues'],
      );
}

/// Comparación entre el chequeo anterior y el reciente (de /v1/historial/comparar).
class ComparacionModel {
  final DateTime fechaAnterior;
  final DateTime fechaReciente;
  final double probAnterior; // 0..1
  final double probReciente; // 0..1
  final double diferenciaPuntos; // en puntos porcentuales
  final List<CambioVariable> cambios;

  ComparacionModel({
    required this.fechaAnterior,
    required this.fechaReciente,
    required this.probAnterior,
    required this.probReciente,
    required this.diferenciaPuntos,
    required this.cambios,
  });

  factory ComparacionModel.fromJson(Map<String, dynamic> j) {
    final ant = Map<String, dynamic>.from(j['anterior'] as Map);
    final rec = Map<String, dynamic>.from(j['reciente'] as Map);
    return ComparacionModel(
      fechaAnterior: DateTime.tryParse('${ant['fecha']}')?.toLocal() ?? DateTime.now(),
      fechaReciente: DateTime.tryParse('${rec['fecha']}')?.toLocal() ?? DateTime.now(),
      probAnterior: ((ant['probabilidad'] ?? 0) as num).toDouble(),
      probReciente: ((rec['probabilidad'] ?? 0) as num).toDouble(),
      diferenciaPuntos: ((j['diferencia_puntos'] ?? 0) as num).toDouble(),
      cambios: ((j['variables_que_cambiaron'] as List?) ?? [])
          .map((e) => CambioVariable.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

