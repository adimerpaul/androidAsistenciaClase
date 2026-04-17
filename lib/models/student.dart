class Student {
  Student({
    this.id,
    required this.carnetIdentidad,
    required this.nombreCompleto,
    required this.fechaNacimiento,
    required this.sexo,
    required this.materia,
    required this.fechaInscripcion,
    required this.celular,
    required this.celularPapa,
    required this.latitud,
    required this.longitud,
  });

  final int? id;
  final String carnetIdentidad;
  final String nombreCompleto;
  final DateTime fechaNacimiento;
  final String sexo;
  final String materia;
  final DateTime fechaInscripcion;
  final String celular;
  final String celularPapa;
  final double latitud;
  final double longitud;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'carnet_identidad': carnetIdentidad,
      'nombre_completo': nombreCompleto,
      'fecha_nacimiento': fechaNacimiento.toIso8601String(),
      'sexo': sexo,
      'materia': materia,
      'fecha_inscripcion': fechaInscripcion.toIso8601String(),
      'celular': celular,
      'celular_papa': celularPapa,
      'latitud': latitud,
      'longitud': longitud,
    };
  }

  factory Student.fromMap(Map<String, Object?> map) {
    return Student(
      id: map['id'] as int?,
      carnetIdentidad: map['carnet_identidad'] as String,
      nombreCompleto: map['nombre_completo'] as String,
      fechaNacimiento: DateTime.parse(map['fecha_nacimiento'] as String),
      sexo: map['sexo'] as String,
      materia: map['materia'] as String,
      fechaInscripcion: DateTime.parse(map['fecha_inscripcion'] as String),
      celular: map['celular'] as String,
      celularPapa: map['celular_papa'] as String,
      latitud: (map['latitud'] as num).toDouble(),
      longitud: (map['longitud'] as num).toDouble(),
    );
  }
}
