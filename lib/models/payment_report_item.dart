import 'payment.dart';
import 'student.dart';

class PaymentReportItem {
  PaymentReportItem({
    required this.payment,
    required this.student,
  });

  final Payment payment;
  final Student student;
}
