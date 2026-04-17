import 'attendance_record.dart';
import 'student.dart';

class AttendanceReportItem {
  AttendanceReportItem({
    required this.record,
    required this.student,
  });

  final AttendanceRecord record;
  final Student student;
}
