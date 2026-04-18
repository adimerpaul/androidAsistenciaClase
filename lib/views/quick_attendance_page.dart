import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../viewmodels/attendance_view_model.dart';
import '../viewmodels/student_view_model.dart';

class QuickAttendancePage extends StatefulWidget {
  const QuickAttendancePage({super.key, required this.isActive});

  final bool isActive;

  @override
  State<QuickAttendancePage> createState() => _QuickAttendancePageState();
}

class _QuickAttendancePageState extends State<QuickAttendancePage> {
  static const Duration _cooldown = AttendanceViewModel.quickAttendanceCooldown;
  static const Duration _invalidCodeThrottle = Duration(seconds: 2);

  final MobileScannerController _scannerController = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.normal,
    formats: <BarcodeFormat>[BarcodeFormat.qrCode],
  );

  final Map<String, DateTime> _recentCodes = <String, DateTime>{};

  bool _isHandlingDetection = false;
  String _statusMessage =
      'Enfoca un QR con el ID del estudiante para registrar asistencia.';
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<StudentViewModel>().loadStudents();
      await _syncScannerState();
    });
  }

  @override
  void didUpdateWidget(covariant QuickAttendancePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      unawaited(_syncScannerState());
    }
  }

  @override
  void dispose() {
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  Future<void> _syncScannerState() async {
    if (widget.isActive) {
      await _scannerController.start();
      return;
    }

    await _scannerController.stop();
  }

  bool _shouldIgnoreCode(String rawValue) {
    final DateTime now = DateTime.now();
    final DateTime? lastSeenAt = _recentCodes[rawValue];

    _recentCodes.removeWhere(
      (String key, DateTime value) => now.difference(value) > _cooldown,
    );

    if (lastSeenAt == null) {
      _recentCodes[rawValue] = now;
      return false;
    }

    final Duration throttle = int.tryParse(rawValue) == null
        ? _invalidCodeThrottle
        : _cooldown;

    if (now.difference(lastSeenAt) < throttle) {
      return true;
    }

    _recentCodes[rawValue] = now;
    return false;
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (!widget.isActive || _isHandlingDetection || capture.barcodes.isEmpty) {
      return;
    }

    final String? rawValue = capture.barcodes.first.rawValue?.trim();
    if (rawValue == null || rawValue.isEmpty || _shouldIgnoreCode(rawValue)) {
      return;
    }

    final int? studentId = int.tryParse(rawValue);
    if (studentId == null) {
      _setStatus(
        'QR no válido. Debe contener solo el ID numérico del estudiante.',
        isError: true,
      );
      return;
    }

    final List<Student> students = context.read<StudentViewModel>().students;
    Student? student;
    for (final Student item in students) {
      if (item.id == studentId) {
        student = item;
        break;
      }
    }

    if (student == null) {
      _setStatus(
        'No existe un estudiante registrado con el ID $studentId.',
        isError: true,
      );
      return;
    }

    _isHandlingDetection = true;

    try {
      final QuickAttendanceResult result = await context
          .read<AttendanceViewModel>()
          .registerQuickAttendance(studentId: studentId);

      if (!mounted) {
        return;
      }

      if (result.registered) {
        _setStatus('Asistencia tomada de ${student.nombreCompleto}.');
        return;
      }

      final int remainingSeconds =
          ((result.remainingCooldown?.inMilliseconds ?? 0) / 1000).ceil();
      _setStatus(
        'Asistencia ya tomada de ${student.nombreCompleto}. '
        'Espera $remainingSeconds s para volver a registrar.',
        isError: true,
      );
    } finally {
      _isHandlingDetection = false;
    }
  }

  void _setStatus(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }

    setState(() {
      _statusMessage = message;
      _statusIsError = isError;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: _scannerController,
      builder: (BuildContext context, MobileScannerState scannerState, Widget? child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Registrar asistencia rápida',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Escanea en tiempo real el QR que contiene el ID del estudiante. '
                        'La misma persona no se registrará otra vez antes de 10 segundos.',
                      ),
                      const SizedBox(height: 20),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: AspectRatio(
                          aspectRatio: 4 / 3,
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              MobileScanner(
                                controller: _scannerController,
                                onDetect: _handleDetection,
                                errorBuilder:
                                    (
                                      BuildContext context,
                                      MobileScannerException error,
                                    ) {
                                      return _ScannerPlaceholder(
                                        message:
                                            error.errorDetails?.message ??
                                            'No se pudo iniciar la cámara.',
                                        isError: true,
                                      );
                                    },
                                placeholderBuilder: (BuildContext context) {
                                  return const _ScannerPlaceholder(
                                    message: 'Inicializando cámara...',
                                  );
                                },
                                fit: BoxFit.cover,
                              ),
                              IgnorePointer(
                                child: Container(
                                  margin: const EdgeInsets.all(28),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.white.withAlpha(220),
                                      width: 3,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 16,
                                right: 16,
                                child: FilledButton.tonalIcon(
                                  onPressed:
                                      scannerState.torchState ==
                                          TorchState.unavailable
                                      ? null
                                      : _scannerController.toggleTorch,
                                  icon: Icon(
                                    scannerState.torchState == TorchState.on
                                        ? Icons.flash_on_outlined
                                        : Icons.flash_off_outlined,
                                  ),
                                  label: const Text('Flash'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _statusIsError
                              ? const Color(0xFFFDECEA)
                              : const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _statusIsError
                                ? const Color(0xFFE57373)
                                : const Color(0xFF81C784),
                          ),
                        ),
                        child: Text(
                          _statusMessage,
                          style: TextStyle(
                            color: _statusIsError
                                ? const Color(0xFFB71C1C)
                                : const Color(0xFF1B5E20),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.isActive
                            ? scannerState.hasCameraPermission
                                  ? 'Cámara activa. QR esperado: número del ID del estudiante.'
                                  : 'Esperando permiso de cámara o inicialización del escáner.'
                            : 'Abre esta sección para activar la cámara.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ScannerPlaceholder extends StatelessWidget {
  const _ScannerPlaceholder({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: isError ? const Color(0xFFFDECEA) : const Color(0xFFF3F6FA),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}
