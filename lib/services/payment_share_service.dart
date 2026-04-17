import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:whatsapp_share2/whatsapp_share2.dart';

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

    final Directory directory = await _getShareDirectory();
    final String fileName =
        'pago_${item.payment.id ?? DateTime.now().millisecondsSinceEpoch}.pdf';
    final File file = File(p.join(directory.path, fileName));
    await file.writeAsBytes(await document.save(), flush: true);
    return file;
  }

  Future<void> sharePaymentPdfToWhatsapp(PaymentReportItem item) async {
    final String phone = _normalizeBoliviaPhone(item.student.celularPapa);
    if (phone.isEmpty) {
      throw Exception('El celular del papa no es valido.');
    }

    final bool installed = await WhatsappShare.isInstalled() ?? false;
    if (!installed) {
      throw Exception('WhatsApp no esta instalado en este dispositivo.');
    }

    final File pdfFile = await generatePaymentPdf(item);
    await WhatsappShare.shareFile(
      phone: phone,
      filePath: <String>[pdfFile.path],
      text:
          'Adjunto comprobante de pago de ${item.student.nombreCompleto}. Estado: ${item.payment.anulado ? 'ANULADO' : 'VIGENTE'}.',
    );
  }

  Future<Directory> _getShareDirectory() async {
    if (Platform.isAndroid) {
      final Directory? externalDirectory = await getExternalStorageDirectory();
      if (externalDirectory != null) {
        return externalDirectory;
      }
    }
    return getTemporaryDirectory();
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
