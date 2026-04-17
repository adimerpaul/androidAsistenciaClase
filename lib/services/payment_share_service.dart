import 'dart:io';

import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/payment_report_item.dart';

class PaymentShareService {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_BO',
    symbol: 'Bs ',
    decimalDigits: 2,
  );

  Future<File> generatePaymentPdf(PaymentReportItem item) async {
    final pw.Document document = pw.Document();
    final String status = item.payment.anulado ? 'ANULADO' : 'VIGENTE';

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'Comprobante de pago',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Estado: $status'),
              pw.SizedBox(height: 20),
              _row('ID pago', '${item.payment.id ?? ''}'),
              _row('Fecha de pago', _dateFormat.format(item.payment.fechaPago)),
              _row('Descripcion', item.payment.descripcion),
              _row('Monto', _currencyFormat.format(item.payment.monto)),
              pw.SizedBox(height: 16),
              pw.Text(
                'Datos del estudiante',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              _row('Nombre', item.student.nombreCompleto),
              _row('CI', item.student.carnetIdentidad),
              _row('Materia', item.student.materia),
              _row('Celular del papa', item.student.celularPapa),
            ],
          );
        },
      ),
    );

    final Directory directory = await _getDocumentsDirectory();
    final String fileName =
        'pago_${item.payment.id ?? DateTime.now().millisecondsSinceEpoch}.pdf';
    final File file = File(p.join(directory.path, fileName));
    await file.writeAsBytes(await document.save(), flush: true);
    return file;
  }

  Future<File> savePaymentPdfToDocuments(PaymentReportItem item) async {
    return generatePaymentPdf(item);
  }

  Future<void> openPdfFile(File file) async {
    final OpenResult result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      throw Exception('No se pudo abrir el PDF en el dispositivo.');
    }
  }

  Uri buildWhatsappUrl(PaymentReportItem item) {
    final String phone = _normalizeBoliviaPhone(item.student.celularPapa);
    if (phone.isEmpty) {
      throw Exception('El celular del papa no es valido.');
    }

    final String message =
        'Hola, le comparto el aviso del pago de ${item.student.nombreCompleto}. '
        'Fecha: ${_dateFormat.format(item.payment.fechaPago)}. '
        'Monto: ${_currencyFormat.format(item.payment.monto)}. '
        'Estado: ${item.payment.anulado ? 'ANULADO' : 'VIGENTE'}.';

    return Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
    );
  }

  Future<Directory> _getDocumentsDirectory() async {
    if (Platform.isAndroid) {
      final Directory? externalDirectory = await getExternalStorageDirectory();
      if (externalDirectory != null) {
        final Directory documentsDirectory = Directory(
          p.join(externalDirectory.path, 'documentos_pago'),
        );
        if (!await documentsDirectory.exists()) {
          await documentsDirectory.create(recursive: true);
        }
        return documentsDirectory;
      }
    }

    final Directory documentsDirectory = await getApplicationDocumentsDirectory();
    final Directory paymentDirectory =
        Directory(p.join(documentsDirectory.path, 'documentos_pago'));
    if (!await paymentDirectory.exists()) {
      await paymentDirectory.create(recursive: true);
    }
    return paymentDirectory;
  }

  String _normalizeBoliviaPhone(String rawPhone) {
    final String digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return '';
    }
    if (digits.startsWith('591')) {
      return digits;
    }
    if (digits.length == 8) {
      return '591$digits';
    }
    return digits;
  }

  pw.Widget _row(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(child: pw.Text(value)),
        ],
      ),
    );
  }
}
