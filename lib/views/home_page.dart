import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/analytics_view_model.dart';
import '../viewmodels/attendance_view_model.dart';
import '../viewmodels/home_view_model.dart';
import '../viewmodels/payment_view_model.dart';
import '../viewmodels/student_view_model.dart';
import '../widgets/app_drawer.dart';
import 'attendance_report_page.dart';
import 'charts_page.dart';
import 'payment_report_page.dart';
import 'quick_attendance_page.dart';
import 'register_attendance_page.dart';
import 'register_payment_page.dart';
import 'students_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _handleDestinationSelected(
    BuildContext context,
    HomeViewModel viewModel,
    int index,
  ) async {
    final StudentViewModel studentViewModel = context.read<StudentViewModel>();
    final PaymentViewModel paymentViewModel = context.read<PaymentViewModel>();
    final AttendanceViewModel attendanceViewModel = context
        .read<AttendanceViewModel>();
    final AnalyticsViewModel analyticsViewModel = context
        .read<AnalyticsViewModel>();

    viewModel.selectIndex(index);

    switch (index) {
      case 0:
        await studentViewModel.loadStudents();
        break;
      case 1:
        await studentViewModel.loadStudents();
        break;
      case 2:
        await paymentViewModel.loadPaymentsForWeek(
          paymentViewModel.selectedDate,
        );
        break;
      case 3:
        await studentViewModel.loadStudents();
        break;
      case 4:
        await studentViewModel.loadStudents();
        break;
      case 5:
        await studentViewModel.loadStudents();
        final int? studentId = attendanceViewModel.selectedStudentId;
        if (studentId != null) {
          await attendanceViewModel.loadAttendanceByStudent(studentId);
        }
        break;
      case 6:
        await analyticsViewModel.loadCharts();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HomeViewModel>(
      builder: (BuildContext context, HomeViewModel viewModel, Widget? child) {
        final List<Widget> pages = <Widget>[
          const StudentsPage(),
          const RegisterPaymentPage(),
          const PaymentReportPage(),
          const RegisterAttendancePage(),
          QuickAttendancePage(isActive: viewModel.selectedIndex == 4),
          const AttendanceReportPage(),
          const ChartsPage(),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(AppDrawer.items[viewModel.selectedIndex].title),
          ),
          drawer: AppDrawer(
            selectedIndex: viewModel.selectedIndex,
            onDestinationSelected: (int index) {
              _handleDestinationSelected(context, viewModel, index);
            },
          ),
          body: IndexedStack(index: viewModel.selectedIndex, children: pages),
        );
      },
    );
  }
}
