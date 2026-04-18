import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/database_service.dart';
import 'viewmodels/analytics_view_model.dart';
import 'viewmodels/attendance_view_model.dart';
import 'viewmodels/home_view_model.dart';
import 'viewmodels/payment_view_model.dart';
import 'viewmodels/student_view_model.dart';
import 'views/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final DatabaseService databaseService = DatabaseService.instance;

  runApp(MyApp(databaseService: databaseService));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.databaseService,
  });

  final DatabaseService databaseService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <ChangeNotifierProvider>[
        ChangeNotifierProvider<HomeViewModel>(
          create: (_) => HomeViewModel(),
        ),
        ChangeNotifierProvider<StudentViewModel>(
          create: (_) => StudentViewModel(databaseService),
        ),
        ChangeNotifierProvider<PaymentViewModel>(
          create: (_) => PaymentViewModel(databaseService),
        ),
        ChangeNotifierProvider<AttendanceViewModel>(
          create: (_) => AttendanceViewModel(databaseService),
        ),
        ChangeNotifierProvider<AnalyticsViewModel>(
          create: (_) => AnalyticsViewModel(databaseService),
        ),
      ],
      child: MaterialApp(
        // debugShowCheckedModeBanner: false,
        title: 'ISTIME Asistencia',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F4C81),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF3F6FA),
          useMaterial3: true,
          cardTheme: const CardThemeData(
            color: Colors.white,
            surfaceTintColor: Colors.transparent,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF16324F),
            surfaceTintColor: Colors.transparent,
          ),
        ),
        home: const HomePage(),
      ),
    );
  }
}
