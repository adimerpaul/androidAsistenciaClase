import 'package:flutter/material.dart';

import '../models/student.dart';

class StudentSelector extends StatelessWidget {
  const StudentSelector({
    super.key,
    required this.students,
    required this.selectedStudentId,
    required this.onChanged,
    this.label = 'Estudiante',
  });

  final List<Student> students;
  final int? selectedStudentId;
  final ValueChanged<int?> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: selectedStudentId,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: students
          .map(
            (Student student) => DropdownMenuItem<int>(
              value: student.id,
              child: Text(student.nombreCompleto),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: (int? value) {
        if (value == null) {
          return 'Seleccione un estudiante';
        }
        return null;
      },
    );
  }
}
