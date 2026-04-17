import 'package:flutter/material.dart';

import '../services/database_service.dart';

class AnalyticsViewModel extends ChangeNotifier {
  AnalyticsViewModel(this._databaseService);

  final DatabaseService _databaseService;

  bool _isLoading = false;
  Map<String, double> _paymentsBySubject = <String, double>{};
  Map<String, int> _attendanceByStudent = <String, int>{};

  bool get isLoading => _isLoading;
  Map<String, double> get paymentsBySubject =>
      Map<String, double>.unmodifiable(_paymentsBySubject);
  Map<String, int> get attendanceByStudent =>
      Map<String, int>.unmodifiable(_attendanceByStudent);

  Future<void> loadCharts() async {
    _isLoading = true;
    notifyListeners();

    _paymentsBySubject = await _databaseService.getPaymentTotalsBySubject();
    _attendanceByStudent = await _databaseService.getAttendanceTotalsByStudent();

    _isLoading = false;
    notifyListeners();
  }
}
