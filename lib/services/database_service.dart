import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/attendance_record.dart';
import '../models/attendance_report_item.dart';
import '../models/payment.dart';
import '../models/payment_report_item.dart';
import '../models/student.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String path = join(dbPath, 'asistencia_app.db');
    return openDatabase(
      path,
      version: 2,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE estudiante(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            carnet_identidad TEXT NOT NULL,
            nombre_completo TEXT NOT NULL,
            fecha_nacimiento TEXT NOT NULL,
            sexo TEXT NOT NULL,
            materia TEXT NOT NULL,
            fecha_inscripcion TEXT NOT NULL,
            celular TEXT NOT NULL,
            celular_papa TEXT NOT NULL,
            latitud REAL NOT NULL,
            longitud REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE pagos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha_pago TEXT NOT NULL,
            descripcion TEXT NOT NULL,
            estudiante_id INTEGER NOT NULL,
            monto REAL NOT NULL,
            anulado INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY(estudiante_id) REFERENCES estudiante(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE asistencia(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fecha_asistencia TEXT NOT NULL,
            descripcion TEXT NOT NULL,
            estudiante_id INTEGER NOT NULL,
            FOREIGN KEY(estudiante_id) REFERENCES estudiante(id) ON DELETE CASCADE
          )
        ''');
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE pagos ADD COLUMN anulado INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
    );
  }

  Future<List<Student>> getStudents() async {
    final Database db = await database;
    final List<Map<String, Object?>> result = await db.query(
      'estudiante',
      orderBy: 'nombre_completo ASC',
    );
    return result.map(Student.fromMap).toList();
  }

  Future<int> insertStudent(Student student) async {
    final Database db = await database;
    return db.insert('estudiante', student.toMap());
  }

  Future<int> updateStudent(Student student) async {
    final Database db = await database;
    return db.update(
      'estudiante',
      student.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[student.id],
    );
  }

  Future<int> deleteStudent(int studentId) async {
    final Database db = await database;
    return db.delete(
      'estudiante',
      where: 'id = ?',
      whereArgs: <Object?>[studentId],
    );
  }

  Future<int> insertPayment(Payment payment) async {
    final Database db = await database;
    return db.insert('pagos', payment.toMap());
  }

  Future<int> annulPayment(int paymentId) async {
    final Database db = await database;
    return db.update(
      'pagos',
      <String, Object?>{'anulado': 1},
      where: 'id = ?',
      whereArgs: <Object?>[paymentId],
    );
  }

  Future<List<PaymentReportItem>> getPaymentsBetween(
    DateTime start,
    DateTime end,
  ) async {
    final Database db = await database;
    final List<Map<String, Object?>> result = await db.rawQuery(
      '''
      SELECT
        pagos.id,
        pagos.fecha_pago,
        pagos.descripcion,
        pagos.estudiante_id,
        pagos.monto,
        pagos.anulado,
        estudiante.id AS s_id,
        estudiante.carnet_identidad,
        estudiante.nombre_completo,
        estudiante.fecha_nacimiento,
        estudiante.sexo,
        estudiante.materia,
        estudiante.fecha_inscripcion,
        estudiante.celular,
        estudiante.celular_papa,
        estudiante.latitud,
        estudiante.longitud
      FROM pagos
      INNER JOIN estudiante ON estudiante.id = pagos.estudiante_id
      WHERE pagos.fecha_pago BETWEEN ? AND ?
      ORDER BY pagos.fecha_pago DESC
      ''',
      <Object?>[start.toIso8601String(), end.toIso8601String()],
    );

    return result.map((Map<String, Object?> row) {
      final Payment payment = Payment.fromMap(row);
      final Student student = Student(
        id: row['s_id'] as int,
        carnetIdentidad: row['carnet_identidad'] as String,
        nombreCompleto: row['nombre_completo'] as String,
        fechaNacimiento: DateTime.parse(row['fecha_nacimiento'] as String),
        sexo: row['sexo'] as String,
        materia: row['materia'] as String,
        fechaInscripcion: DateTime.parse(row['fecha_inscripcion'] as String),
        celular: row['celular'] as String,
        celularPapa: row['celular_papa'] as String,
        latitud: (row['latitud'] as num).toDouble(),
        longitud: (row['longitud'] as num).toDouble(),
      );
      return PaymentReportItem(payment: payment, student: student);
    }).toList();
  }

  Future<int> insertAttendance(AttendanceRecord record) async {
    final Database db = await database;
    return db.insert('asistencia', record.toMap());
  }

  Future<AttendanceRecord?> getLatestAttendanceByStudent(int studentId) async {
    final Database db = await database;
    final List<Map<String, Object?>> result = await db.query(
      'asistencia',
      where: 'estudiante_id = ?',
      whereArgs: <Object?>[studentId],
      orderBy: 'fecha_asistencia DESC',
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return AttendanceRecord.fromMap(result.first);
  }

  Future<List<AttendanceReportItem>> getAttendanceByStudent(
    int studentId,
  ) async {
    final Database db = await database;
    final List<Map<String, Object?>> result = await db.rawQuery(
      '''
      SELECT
        asistencia.id,
        asistencia.fecha_asistencia,
        asistencia.descripcion,
        asistencia.estudiante_id,
        estudiante.carnet_identidad,
        estudiante.nombre_completo,
        estudiante.fecha_nacimiento,
        estudiante.sexo,
        estudiante.materia,
        estudiante.fecha_inscripcion,
        estudiante.celular,
        estudiante.celular_papa,
        estudiante.latitud,
        estudiante.longitud
      FROM asistencia
      INNER JOIN estudiante ON estudiante.id = asistencia.estudiante_id
      WHERE asistencia.estudiante_id = ?
      ORDER BY asistencia.fecha_asistencia DESC
      ''',
      <Object?>[studentId],
    );

    return result.map((Map<String, Object?> row) {
      final AttendanceRecord record = AttendanceRecord.fromMap(row);
      final Student student = Student(
        id: row['estudiante_id'] as int,
        carnetIdentidad: row['carnet_identidad'] as String,
        nombreCompleto: row['nombre_completo'] as String,
        fechaNacimiento: DateTime.parse(row['fecha_nacimiento'] as String),
        sexo: row['sexo'] as String,
        materia: row['materia'] as String,
        fechaInscripcion: DateTime.parse(row['fecha_inscripcion'] as String),
        celular: row['celular'] as String,
        celularPapa: row['celular_papa'] as String,
        latitud: (row['latitud'] as num).toDouble(),
        longitud: (row['longitud'] as num).toDouble(),
      );
      return AttendanceReportItem(record: record, student: student);
    }).toList();
  }

  Future<Map<String, double>> getPaymentTotalsBySubject() async {
    final Database db = await database;
    final List<Map<String, Object?>> result = await db.rawQuery('''
      SELECT estudiante.materia, COALESCE(SUM(pagos.monto), 0) AS total
      FROM estudiante
      LEFT JOIN pagos ON pagos.estudiante_id = estudiante.id AND pagos.anulado = 0
      GROUP BY estudiante.materia
      ORDER BY estudiante.materia ASC
      ''');

    return Map<String, double>.fromEntries(
      result.map(
        (Map<String, Object?> row) => MapEntry(
          row['materia'] as String,
          (row['total'] as num).toDouble(),
        ),
      ),
    );
  }

  Future<Map<String, int>> getAttendanceTotalsByStudent() async {
    final Database db = await database;
    final List<Map<String, Object?>> result = await db.rawQuery('''
      SELECT estudiante.nombre_completo, COUNT(asistencia.id) AS total
      FROM estudiante
      LEFT JOIN asistencia ON asistencia.estudiante_id = estudiante.id
      GROUP BY estudiante.id
      ORDER BY total DESC, estudiante.nombre_completo ASC
      ''');

    return Map<String, int>.fromEntries(
      result.map(
        (Map<String, Object?> row) =>
            MapEntry(row['nombre_completo'] as String, row['total'] as int),
      ),
    );
  }
}
