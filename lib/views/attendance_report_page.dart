import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/attendance_report_item.dart';
import '../models/student.dart';
import '../viewmodels/attendance_view_model.dart';
import '../viewmodels/student_view_model.dart';
import '../widgets/student_selector.dart';

class AttendanceReportPage extends StatefulWidget {
  const AttendanceReportPage({super.key});

  @override
  State<AttendanceReportPage> createState() => _AttendanceReportPageState();
}

class _AttendanceReportPageState extends State<AttendanceReportPage> {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  int? _selectedStudentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentViewModel>().loadStudents();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Student> students = context.watch<StudentViewModel>().students;

    return Consumer<AttendanceViewModel>(
      builder: (BuildContext context, AttendanceViewModel viewModel, Widget? child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Consulta de asistencia',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text('Selecciona un estudiante para listar todas sus asistencias.'),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      StudentSelector(
                        students: students,
                        selectedStudentId: _selectedStudentId,
                        onChanged: (int? value) async {
                          setState(() {
                            _selectedStudentId = value;
                          });
                          if (value != null) {
                            await context
                                .read<AttendanceViewModel>()
                                .loadAttendanceByStudent(value);
                          }
                        },
                        label: 'Filtrar por estudiante',
                      ),
                      const SizedBox(height: 20),
                      if (viewModel.isLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else
                        _AttendanceTable(
                          records: viewModel.records,
                          dateFormat: _dateFormat,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AttendanceTable extends StatelessWidget {
  const _AttendanceTable({
    required this.records,
    required this.dateFormat,
  });

  final List<AttendanceReportItem> records;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Text('No hay asistencias para el estudiante seleccionado.');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const <DataColumn>[
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Fecha asistencia')),
          DataColumn(label: Text('Descripción')),
          DataColumn(label: Text('Estudiante')),
        ],
        rows: records
            .map(
              (AttendanceReportItem item) => DataRow(
                cells: <DataCell>[
                  DataCell(Text('${item.record.id ?? ''}')),
                  DataCell(Text(dateFormat.format(item.record.fechaAsistencia))),
                  DataCell(Text(item.record.descripcion)),
                  DataCell(Text(item.student.nombreCompleto)),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}
