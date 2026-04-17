import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/attendance_record.dart';
import '../models/student.dart';
import '../viewmodels/attendance_view_model.dart';
import '../viewmodels/student_view_model.dart';
import '../widgets/student_selector.dart';

class RegisterAttendancePage extends StatefulWidget {
  const RegisterAttendancePage({super.key});

  @override
  State<RegisterAttendancePage> createState() => _RegisterAttendancePageState();
}

class _RegisterAttendancePageState extends State<RegisterAttendancePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descripcionController = TextEditingController(
    text: 'Asistencia registrada',
  );
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  int? _selectedStudentId;
  DateTime _attendanceDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentViewModel>().loadStudents();
    });
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _attendanceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _attendanceDate = picked;
      });
    }
  }

  Future<void> _saveAttendance() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final AttendanceRecord record = AttendanceRecord(
      fechaAsistencia: _attendanceDate,
      descripcion: _descripcionController.text.trim(),
      estudianteId: _selectedStudentId!,
    );

    await context.read<AttendanceViewModel>().registerAttendance(record);

    setState(() {
      _selectedStudentId = null;
      _attendanceDate = DateTime.now();
      _descripcionController.text = 'Asistencia registrada';
    });

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Asistencia registrada')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Student> students = context.watch<StudentViewModel>().students;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Registrar asistencia',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Busca el estudiante y guarda su asistencia del día.',
                    ),
                    const SizedBox(height: 20),
                    StudentSelector(
                      students: students,
                      selectedStudentId: _selectedStudentId,
                      onChanged: (int? value) {
                        setState(() {
                          _selectedStudentId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.event_note_outlined),
                      label: Text('Fecha: ${_dateFormat.format(_attendanceDate)}'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descripcionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) =>
                          value == null || value.trim().isEmpty ? 'Campo obligatorio' : null,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: students.isEmpty ? null : _saveAttendance,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Guardar asistencia'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
