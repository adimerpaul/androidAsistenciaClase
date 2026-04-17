class Payment {
  Payment({
    this.id,
    required this.fechaPago,
    required this.descripcion,
    required this.estudianteId,
    required this.monto,
    this.anulado = false,
  });

  final int? id;
  final DateTime fechaPago;
  final String descripcion;
  final int estudianteId;
  final double monto;
  final bool anulado;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'fecha_pago': fechaPago.toIso8601String(),
      'descripcion': descripcion,
      'estudiante_id': estudianteId,
      'monto': monto,
      'anulado': anulado ? 1 : 0,
    };
  }

  factory Payment.fromMap(Map<String, Object?> map) {
    return Payment(
      id: map['id'] as int?,
      fechaPago: DateTime.parse(map['fecha_pago'] as String),
      descripcion: map['descripcion'] as String,
      estudianteId: map['estudiante_id'] as int,
      monto: (map['monto'] as num).toDouble(),
      anulado: ((map['anulado'] as num?) ?? 0) == 1,
    );
  }
}
