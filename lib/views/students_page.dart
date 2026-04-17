import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../viewmodels/student_view_model.dart';
import '../widgets/summary_card.dart';

class StudentsPage extends StatefulWidget {
  const StudentsPage({super.key});

  @override
  State<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends State<StudentsPage> {
  final MapController _mapController = MapController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _ciController = TextEditingController();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _celularController = TextEditingController();
  final TextEditingController _celularPapaController = TextEditingController();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  DateTime? _fechaNacimiento;
  DateTime _fechaInscripcion = DateTime.now();
  String _sexo = 'Masculino';
  String _materia = 'Basquet';
  LatLng? _selectedLocation;
  bool _isLocating = false;
  Student? _editingStudent;

  static const LatLng _defaultCenter = LatLng(-17.9647, -67.1060);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StudentViewModel>().loadStudents();
      _requestLocationPermissionOnStart();
    });
  }

  @override
  void dispose() {
    _ciController.dispose();
    _nombreController.dispose();
    _celularController.dispose();
    _celularPapaController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required DateTime initialDate,
    required ValueChanged<DateTime> onDateSelected,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate ?? DateTime(1970),
      lastDate: lastDate ?? DateTime(2100),
    );
    if (picked != null) {
      onDateSelected(picked);
    }
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_fechaNacimiento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione la fecha de nacimiento')),
      );
      return;
    }
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione una ubicacion en el mapa')),
      );
      return;
    }

    final bool isEditing = _editingStudent != null;
    final Student student = Student(
      id: _editingStudent?.id,
      carnetIdentidad: _ciController.text.trim(),
      nombreCompleto: _nombreController.text.trim(),
      fechaNacimiento: _fechaNacimiento!,
      sexo: _sexo,
      materia: _materia,
      fechaInscripcion: _fechaInscripcion,
      celular: _celularController.text.trim(),
      celularPapa: _celularPapaController.text.trim(),
      latitud: _selectedLocation!.latitude,
      longitud: _selectedLocation!.longitude,
    );

    if (isEditing) {
      await context.read<StudentViewModel>().updateStudent(student);
    } else {
      await context.read<StudentViewModel>().addStudent(student);
    }

    _resetForm();

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEditing ? 'Estudiante actualizado' : 'Estudiante registrado',
        ),
      ),
    );
  }

  void _startEditing(Student student) {
    _ciController.text = student.carnetIdentidad;
    _nombreController.text = student.nombreCompleto;
    _celularController.text = student.celular;
    _celularPapaController.text = student.celularPapa;

    final LatLng studentLocation = LatLng(student.latitud, student.longitud);

    setState(() {
      _editingStudent = student;
      _fechaNacimiento = student.fechaNacimiento;
      _fechaInscripcion = student.fechaInscripcion;
      _sexo = student.sexo;
      _materia = student.materia;
      _selectedLocation = studentLocation;
    });

    _mapController.move(studentLocation, 15);
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _ciController.clear();
    _nombreController.clear();
    _celularController.clear();
    _celularPapaController.clear();

    setState(() {
      _editingStudent = null;
      _fechaNacimiento = null;
      _fechaInscripcion = DateTime.now();
      _sexo = 'Masculino';
      _materia = 'Basquet';
      _selectedLocation = null;
    });

    _mapController.move(_defaultCenter, 13);
  }

  Future<void> _deleteStudent(Student student) async {
    final StudentViewModel studentViewModel = context.read<StudentViewModel>();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Eliminar estudiante'),
          content: Text(
            'Se eliminara a ${student.nombreCompleto} y tambien sus pagos y asistencias registradas. Deseas continuar?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await studentViewModel.deleteStudent(student.id!);

    if (_editingStudent?.id == student.id) {
      _resetForm();
    }

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Estudiante eliminado')),
    );
  }

  Future<void> _goToCurrentLocation() async {
    if (_isLocating) {
      return;
    }

    setState(() {
      _isLocating = true;
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se concedio permiso para acceder a la ubicacion.'),
          ),
        );
        return;
      }

      final Position position = await Geolocator.getCurrentPosition();
      final LatLng currentLocation = LatLng(position.latitude, position.longitude);

      _mapController.move(currentLocation, 16);
      setState(() {
        _selectedLocation = currentLocation;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo obtener tu ubicacion actual.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  Future<void> _requestLocationPermissionOnStart() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Activa la ubicacion del dispositivo para usar el mapa.'),
          ),
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El permiso de ubicacion es necesario para centrar el mapa.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo verificar el permiso de ubicacion al iniciar.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StudentViewModel>(
      builder: (BuildContext context, StudentViewModel viewModel, Widget? child) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool verticalLayout = constraints.maxWidth < 1100;
            final Widget formCard = _StudentFormCard(
              formKey: _formKey,
              ciController: _ciController,
              nombreController: _nombreController,
              celularController: _celularController,
              celularPapaController: _celularPapaController,
              dateFormat: _dateFormat,
              fechaNacimiento: _fechaNacimiento,
              fechaInscripcion: _fechaInscripcion,
              sexo: _sexo,
              materia: _materia,
              selectedLocation: _selectedLocation,
              defaultCenter: _defaultCenter,
              mapController: _mapController,
              isLocating: _isLocating,
              editingStudent: _editingStudent,
              onBirthDateTap: () => _pickDate(
                initialDate: _fechaNacimiento ?? DateTime(2012),
                lastDate: DateTime.now(),
                onDateSelected: (DateTime date) {
                  setState(() {
                    _fechaNacimiento = date;
                  });
                },
              ),
              onEnrollmentDateTap: () => _pickDate(
                initialDate: _fechaInscripcion,
                onDateSelected: (DateTime date) {
                  setState(() {
                    _fechaInscripcion = date;
                  });
                },
              ),
              onSexoChanged: (String? value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _sexo = value;
                });
              },
              onMateriaChanged: (String? value) {
                if (value == null) {
                  return;
                }
                setState(() {
                  _materia = value;
                });
              },
              onMapTap: (LatLng location) {
                setState(() {
                  _selectedLocation = location;
                });
              },
              onGoToCurrentLocation: _goToCurrentLocation,
              onCancelEdit: _resetForm,
              onSave: _saveStudent,
            );

            final Widget listCard = _StudentListCard(
              students: viewModel.students,
              isLoading: viewModel.isLoading,
              dateFormat: _dateFormat,
              onEdit: _startEditing,
              onDelete: _deleteStudent,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Estudiantes',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Registra al estudiante, selecciona la materia y marca su ubicacion en el mapa.',
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      SizedBox(
                        width: 280,
                        child: SummaryCard(
                          title: 'Total de estudiantes',
                          value: '${viewModel.students.length}',
                          icon: Icons.groups_2_outlined,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: viewModel.loadStudents,
                        icon: const Icon(Icons.refresh_outlined),
                        label: const Text('Actualizar lista'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (verticalLayout) ...<Widget>[
                    formCard,
                    const SizedBox(height: 20),
                    listCard,
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 11, child: formCard),
                        const SizedBox(width: 20),
                        Expanded(flex: 12, child: listCard),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _StudentFormCard extends StatelessWidget {
  const _StudentFormCard({
    required this.formKey,
    required this.ciController,
    required this.nombreController,
    required this.celularController,
    required this.celularPapaController,
    required this.dateFormat,
    required this.fechaNacimiento,
    required this.fechaInscripcion,
    required this.sexo,
    required this.materia,
    required this.selectedLocation,
    required this.defaultCenter,
    required this.mapController,
    required this.isLocating,
    required this.editingStudent,
    required this.onBirthDateTap,
    required this.onEnrollmentDateTap,
    required this.onSexoChanged,
    required this.onMateriaChanged,
    required this.onMapTap,
    required this.onGoToCurrentLocation,
    required this.onCancelEdit,
    required this.onSave,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController ciController;
  final TextEditingController nombreController;
  final TextEditingController celularController;
  final TextEditingController celularPapaController;
  final DateFormat dateFormat;
  final DateTime? fechaNacimiento;
  final DateTime fechaInscripcion;
  final String sexo;
  final String materia;
  final LatLng? selectedLocation;
  final LatLng defaultCenter;
  final MapController mapController;
  final bool isLocating;
  final Student? editingStudent;
  final VoidCallback onBirthDateTap;
  final VoidCallback onEnrollmentDateTap;
  final ValueChanged<String?> onSexoChanged;
  final ValueChanged<String?> onMateriaChanged;
  final ValueChanged<LatLng> onMapTap;
  final VoidCallback onGoToCurrentLocation;
  final VoidCallback onCancelEdit;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final LatLng mapCenter = selectedLocation ?? defaultCenter;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                editingStudent == null
                    ? 'Registro de estudiante'
                    : 'Editar estudiante',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (editingStudent != null) ...<Widget>[
                const SizedBox(height: 8),
                Text('Editando a ${editingStudent!.nombreCompleto}'),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: ciController,
                decoration: const InputDecoration(
                  labelText: 'Carnet de identidad',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) =>
                    value == null || value.trim().isEmpty ? 'Campo obligatorio' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo',
                  border: OutlineInputBorder(),
                ),
                validator: (String? value) =>
                    value == null || value.trim().isEmpty ? 'Campo obligatorio' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: sexo,
                      decoration: const InputDecoration(
                        labelText: 'Sexo',
                        border: OutlineInputBorder(),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'Masculino', child: Text('Masculino')),
                        DropdownMenuItem(value: 'Femenino', child: Text('Femenino')),
                      ],
                      onChanged: onSexoChanged,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: materia,
                      decoration: const InputDecoration(
                        labelText: 'Materia',
                        border: OutlineInputBorder(),
                      ),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'Basquet', child: Text('Basquet')),
                        DropdownMenuItem(value: 'Futbol', child: Text('Futbol')),
                        DropdownMenuItem(value: 'Volley', child: Text('Volley')),
                      ],
                      onChanged: onMateriaChanged,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onBirthDateTap,
                      icon: const Icon(Icons.cake_outlined),
                      label: Text(
                        fechaNacimiento == null
                            ? 'Fecha de nacimiento'
                            : 'Nacimiento: ${dateFormat.format(fechaNacimiento!)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onEnrollmentDateTap,
                      icon: const Icon(Icons.event_available_outlined),
                      label: Text(
                        'Inscripcion: ${dateFormat.format(fechaInscripcion)}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: celularController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Celular',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) => value == null || value.trim().isEmpty
                          ? 'Campo obligatorio'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: celularPapaController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Celular del papa',
                        border: OutlineInputBorder(),
                      ),
                      validator: (String? value) => value == null || value.trim().isEmpty
                          ? 'Campo obligatorio'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Ubicacion del estudiante',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 280,
                  child: Stack(
                    children: <Widget>[
                      FlutterMap(
                        mapController: mapController,
                        options: MapOptions(
                          initialCenter: mapCenter,
                          initialZoom: selectedLocation == null ? 13 : 14,
                          onTap: (_, LatLng latLng) => onMapTap(latLng),
                        ),
                        children: <Widget>[
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.example.asistencia',
                          ),
                          MarkerLayer(
                            markers: selectedLocation == null
                                ? const <Marker>[]
                                : <Marker>[
                                    Marker(
                                      point: selectedLocation!,
                                      width: 50,
                                      height: 50,
                                      child: const Icon(
                                        Icons.location_on,
                                        color: Colors.red,
                                        size: 42,
                                      ),
                                    ),
                                  ],
                          ),
                        ],
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Material(
                          color: Colors.white,
                          elevation: 4,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: isLocating ? null : onGoToCurrentLocation,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: isLocating
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.4),
                                    )
                                  : const Icon(Icons.my_location_outlined),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                selectedLocation == null
                    ? 'Haz clic en el mapa para fijar latitud y longitud.'
                    : 'Lat: ${selectedLocation!.latitude.toStringAsFixed(6)} | Lng: ${selectedLocation!.longitude.toStringAsFixed(6)}',
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  if (editingStudent != null) ...<Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onCancelEdit,
                        icon: const Icon(Icons.close_outlined),
                        label: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onSave,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        editingStudent == null
                            ? 'Guardar estudiante'
                            : 'Actualizar estudiante',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentListCard extends StatelessWidget {
  const _StudentListCard({
    required this.students,
    required this.isLoading,
    required this.dateFormat,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Student> students;
  final bool isLoading;
  final DateFormat dateFormat;
  final ValueChanged<Student> onEdit;
  final ValueChanged<Student> onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Tabla de estudiantes',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (students.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('No hay estudiantes registrados todavia.'),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const <DataColumn>[
                    DataColumn(label: Text('ID')),
                    DataColumn(label: Text('CI')),
                    DataColumn(label: Text('Nombre completo')),
                    DataColumn(label: Text('Nacimiento')),
                    DataColumn(label: Text('Sexo')),
                    DataColumn(label: Text('Materia')),
                    DataColumn(label: Text('Inscripcion')),
                    DataColumn(label: Text('Celular')),
                    DataColumn(label: Text('Celular papa')),
                    DataColumn(label: Text('Lat')),
                    DataColumn(label: Text('Lng')),
                    DataColumn(label: Text('Acciones')),
                  ],
                  rows: students
                      .map(
                        (Student student) => DataRow(
                          cells: <DataCell>[
                            DataCell(Text('${student.id ?? ''}')),
                            DataCell(Text(student.carnetIdentidad)),
                            DataCell(Text(student.nombreCompleto)),
                            DataCell(Text(dateFormat.format(student.fechaNacimiento))),
                            DataCell(Text(student.sexo)),
                            DataCell(Text(student.materia)),
                            DataCell(Text(dateFormat.format(student.fechaInscripcion))),
                            DataCell(Text(student.celular)),
                            DataCell(Text(student.celularPapa)),
                            DataCell(Text(student.latitud.toStringAsFixed(5))),
                            DataCell(Text(student.longitud.toStringAsFixed(5))),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  IconButton(
                                    tooltip: 'Editar',
                                    onPressed: () => onEdit(student),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: 'Eliminar',
                                    onPressed: () => onDelete(student),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
