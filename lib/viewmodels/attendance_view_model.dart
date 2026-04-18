import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../models/attendance_report_item.dart';
import '../services/database_service.dart';

class QuickAttendanceResult {
  const QuickAttendanceResult({
    required this.registered,
    required this.record,
    this.remainingCooldown,
  });

  final bool registered;
  final AttendanceRecord? record;
  final Duration? remainingCooldown;
}

class AttendanceViewModel extends ChangeNotifier {
  AttendanceViewModel(this._databaseService);

  static const Duration quickAttendanceCooldown = Duration(seconds: 10);

  final DatabaseService _databaseService;
  final List<AttendanceReportItem> _records = <AttendanceReportItem>[];
  bool _isLoading = false;
  int? _selectedStudentId;

  List<AttendanceReportItem> get records =>
      List<AttendanceReportItem>.unmodifiable(_records);
  bool get isLoading => _isLoading;
  int? get selectedStudentId => _selectedStudentId;

  Future<void> registerAttendance(AttendanceRecord record) async {
    await _databaseService.insertAttendance(record);
    await loadAttendanceByStudent(record.estudianteId);
  }

  Future<QuickAttendanceResult> registerQuickAttendance({
    required int studentId,
    String description = 'Asistencia registrada por QR',
    DateTime? takenAt,
    Duration cooldown = quickAttendanceCooldown,
  }) async {
    final DateTime attendanceTime = takenAt ?? DateTime.now();
    final AttendanceRecord? latestRecord = await _databaseService
        .getLatestAttendanceByStudent(studentId);

    if (latestRecord != null) {
      final DateTime nextAllowedTime = latestRecord.fechaAsistencia.add(
        cooldown,
      );

      if (attendanceTime.isBefore(nextAllowedTime)) {
        return QuickAttendanceResult(
          registered: false,
          record: latestRecord,
          remainingCooldown: nextAllowedTime.difference(attendanceTime),
        );
      }
    }

    final AttendanceRecord record = AttendanceRecord(
      fechaAsistencia: attendanceTime,
      descripcion: description,
      estudianteId: studentId,
    );

    await registerAttendance(record);

    return QuickAttendanceResult(registered: true, record: record);
  }

  Future<void> loadAttendanceByStudent(int studentId) async {
    _selectedStudentId = studentId;
    _isLoading = true;
    notifyListeners();

    _records
      ..clear()
      ..addAll(await _databaseService.getAttendanceByStudent(studentId));

    _isLoading = false;
    notifyListeners();
  }
}
