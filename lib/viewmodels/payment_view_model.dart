import 'package:flutter/material.dart';

import '../models/payment.dart';
import '../models/payment_report_item.dart';
import '../services/database_service.dart';

class PaymentViewModel extends ChangeNotifier {
  PaymentViewModel(this._databaseService);

  final DatabaseService _databaseService;
  final List<PaymentReportItem> _weeklyPayments = <PaymentReportItem>[];

  bool _isLoading = false;
  DateTime _selectedDate = DateTime.now();
  double _weekTotal = 0;

  List<PaymentReportItem> get weeklyPayments =>
      List<PaymentReportItem>.unmodifiable(_weeklyPayments);
  bool get isLoading => _isLoading;
  DateTime get selectedDate => _selectedDate;
  double get weekTotal => _weekTotal;

  Future<void> registerPayment(Payment payment) async {
    await _databaseService.insertPayment(payment);
    await loadPaymentsForWeek(_selectedDate);
  }

  Future<void> annulPayment(int paymentId) async {
    await _databaseService.annulPayment(paymentId);
    await loadPaymentsForWeek(_selectedDate);
  }

  Future<void> loadPaymentsForWeek(DateTime date) async {
    _selectedDate = date;
    _isLoading = true;
    notifyListeners();

    final DateTime start = _startOfWeek(date);
    final DateTime end = _endOfWeek(date);
    final List<PaymentReportItem> result =
        await _databaseService.getPaymentsBetween(start, end);

    _weeklyPayments
      ..clear()
      ..addAll(result);
    _weekTotal = result.fold<double>(
      0,
      (double value, PaymentReportItem item) =>
          value + (item.payment.anulado ? 0 : item.payment.monto),
    );

    _isLoading = false;
    notifyListeners();
  }

  DateTime _startOfWeek(DateTime date) {
    final int diff = date.weekday - DateTime.monday;
    return DateTime(date.year, date.month, date.day).subtract(
      Duration(days: diff),
    );
  }

  DateTime _endOfWeek(DateTime date) {
    final DateTime start = _startOfWeek(date);
    return start.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
  }
}
