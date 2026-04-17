import 'package:flutter/material.dart';

import '../models/attendance_record.dart';
import '../models/attendance_report_item.dart';
import '../services/database_service.dart';

class AttendanceViewModel extends ChangeNotifier {
  AttendanceViewModel(this._databaseService);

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
