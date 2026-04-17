class AttendanceRecord {
  AttendanceRecord({
    this.id,
    required this.fechaAsistencia,
    required this.descripcion,
    required this.estudianteId,
  });

  final int? id;
  final DateTime fechaAsistencia;
  final String descripcion;
  final int estudianteId;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'fecha_asistencia': fechaAsistencia.toIso8601String(),
      'descripcion': descripcion,
      'estudiante_id': estudianteId,
    };
  }

  factory AttendanceRecord.fromMap(Map<String, Object?> map) {
    return AttendanceRecord(
      id: map['id'] as int?,
      fechaAsistencia: DateTime.parse(map['fecha_asistencia'] as String),
      descripcion: map['descripcion'] as String,
      estudianteId: map['estudiante_id'] as int,
    );
  }
}
