import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/payment.dart';
import '../models/student.dart';
import '../viewmodels/payment_view_model.dart';
import '../viewmodels/student_view_model.dart';
import '../widgets/student_selector.dart';

class RegisterPaymentPage extends StatefulWidget {
  const RegisterPaymentPage({super.key});

  @override
  State<RegisterPaymentPage> createState() => _RegisterPaymentPageState();
}

class _RegisterPaymentPageState extends State<RegisterPaymentPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _montoController = TextEditingController();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  int? _selectedStudentId;
  DateTime _paymentDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentViewModel>().loadStudents();
      context.read<PaymentViewModel>().loadPaymentsForWeek(DateTime.now());
    });
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    _montoController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _paymentDate = picked;
      });
    }
  }

  Future<void> _savePayment() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final Payment payment = Payment(
      fechaPago: _paymentDate,
      descripcion: _descripcionController.text.trim(),
      estudianteId: _selectedStudentId!,
      monto: double.parse(_montoController.text.trim()),
    );

    await context.read<PaymentViewModel>().registerPayment(payment);

    _formKey.currentState!.reset();
    _descripcionController.clear();
    _montoController.clear();
    setState(() {
      _selectedStudentId = null;
      _paymentDate = DateTime.now();
    });

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pago registrado')),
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
                      'Registrar pago',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Selecciona al estudiante y registra el monto pagado.',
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
                      icon: const Icon(Icons.event_outlined),
                      label: Text('Fecha de pago: ${_dateFormat.format(_paymentDate)}'),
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
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _montoController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Monto',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Campo obligatorio';
                        }
                        return double.tryParse(value.trim()) == null
                            ? 'Ingrese un monto válido'
                            : null;
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: students.isEmpty ? null : _savePayment,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Guardar pago'),
                      ),
                    ),
                    if (students.isEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      const Text('Primero debes registrar al menos un estudiante.'),
                    ],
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
