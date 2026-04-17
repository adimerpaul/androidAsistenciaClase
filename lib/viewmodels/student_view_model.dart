import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/database_service.dart';

class StudentViewModel extends ChangeNotifier {
  StudentViewModel(this._databaseService);

  final DatabaseService _databaseService;

  final List<Student> _students = <Student>[];
  bool _isLoading = false;

  List<Student> get students => List<Student>.unmodifiable(_students);
  bool get isLoading => _isLoading;

  Future<void> loadStudents() async {
    _isLoading = true;
    notifyListeners();

    _students
      ..clear()
      ..addAll(await _databaseService.getStudents());

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addStudent(Student student) async {
    await _databaseService.insertStudent(student);
    await loadStudents();
  }

  Future<void> updateStudent(Student student) async {
    await _databaseService.updateStudent(student);
    await loadStudents();
  }

  Future<void> deleteStudent(int studentId) async {
    await _databaseService.deleteStudent(studentId);
    await loadStudents();
  }
}
