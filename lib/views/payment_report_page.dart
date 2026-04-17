import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/payment_report_item.dart';
import '../services/payment_share_service.dart';
import '../viewmodels/payment_view_model.dart';
import '../widgets/summary_card.dart';

class PaymentReportPage extends StatefulWidget {
  const PaymentReportPage({super.key});

  @override
  State<PaymentReportPage> createState() => _PaymentReportPageState();
}

class _PaymentReportPageState extends State<PaymentReportPage> {
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_BO',
    symbol: 'Bs ',
    decimalDigits: 2,
  );
  final PaymentShareService _paymentShareService = PaymentShareService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PaymentViewModel>().loadPaymentsForWeek(DateTime.now());
    });
  }

  Future<void> _pickReferenceDate() async {
    final PaymentViewModel viewModel = context.read<PaymentViewModel>();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: viewModel.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      await viewModel.loadPaymentsForWeek(picked);
    }
  }

  Future<void> _handleAction(String action, PaymentReportItem item) async {
    final PaymentViewModel paymentViewModel = context.read<PaymentViewModel>();

    if (action == 'annul') {
      if (item.payment.anulado) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ese pago ya esta anulado.')),
        );
        return;
      }

      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: const Text('Anular pago'),
            content: Text(
              'Se anulara el pago ${item.payment.id} de ${item.student.nombreCompleto}. Deseas continuar?',
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Anular'),
              ),
            ],
          );
        },
      );

      if (confirmed != true) {
        return;
      }

      await paymentViewModel.annulPayment(item.payment.id!);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pago anulado correctamente.')),
      );
      return;
    }

    if (action == 'pdf') {
      try {
        final file = await _paymentShareService.savePaymentPdfToDocuments(item);
        await _paymentShareService.openPdfFile(file);
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF guardado y abierto: ${file.path}'),
          ),
        );
      } catch (error) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
        );
      }
      return;
    }

    if (action == 'whatsapp_url') {
      try {
        final Uri whatsappUri = _paymentShareService.buildWhatsappUrl(item);
        final bool launched = await launchUrl(
          whatsappUri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo abrir la URL de WhatsApp.'),
            ),
          );
        }
      } catch (error) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PaymentViewModel>(
      builder: (BuildContext context, PaymentViewModel viewModel, Widget? child) {
        final DateTime start =
            viewModel.selectedDate.subtract(Duration(days: viewModel.selectedDate.weekday - 1));
        final DateTime end = start.add(const Duration(days: 6));

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Consulta semanal de pagos',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Filtra pagos entre el inicio y fin de la semana seleccionada.',
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: <Widget>[
                  SizedBox(
                    width: 300,
                    child: SummaryCard(
                      title: 'Total de la semana',
                      value: _currencyFormat.format(viewModel.weekTotal),
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickReferenceDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      'Semana: ${_dateFormat.format(start)} - ${_dateFormat.format(end)}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: viewModel.isLoading
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : _PaymentReportTable(
                          items: viewModel.weeklyPayments,
                          dateFormat: _dateFormat,
                          currencyFormat: _currencyFormat,
                          onActionSelected: _handleAction,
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

class _PaymentReportTable extends StatelessWidget {
  const _PaymentReportTable({
    required this.items,
    required this.dateFormat,
    required this.currencyFormat,
    required this.onActionSelected,
  });

  final List<PaymentReportItem> items;
  final DateFormat dateFormat;
  final NumberFormat currencyFormat;
  final Future<void> Function(String action, PaymentReportItem item) onActionSelected;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('No hay pagos registrados para esa semana.');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const <DataColumn>[
          DataColumn(label: Text('Opciones')),
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Fecha pago')),
          DataColumn(label: Text('Descripcion')),
          DataColumn(label: Text('Estudiante')),
          DataColumn(label: Text('Monto')),
          DataColumn(label: Text('Estado')),
        ],
        rows: items
            .map(
              (PaymentReportItem item) => DataRow(
                cells: <DataCell>[
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Opciones',
                      onSelected: (String value) => onActionSelected(value, item),
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          value: 'annul',
                          enabled: !item.payment.anulado,
                          child: const Text('Anular monto'),
                        ),
                        const PopupMenuItem<String>(
                          value: 'pdf',
                          child: Text('Descargar PDF'),
                        ),
                        const PopupMenuItem<String>(
                          value: 'whatsapp_url',
                          child: Text('Abrir WhatsApp por URL'),
                        ),
                      ],
                      child: const Icon(Icons.more_vert),
                    ),
                  ),
                  DataCell(Text('${item.payment.id ?? ''}')),
                  DataCell(Text(dateFormat.format(item.payment.fechaPago))),
                  DataCell(Text(item.payment.descripcion)),
                  DataCell(Text(item.student.nombreCompleto)),
                  DataCell(
                    Text(
                      currencyFormat.format(item.payment.monto),
                      style: TextStyle(
                        decoration:
                            item.payment.anulado ? TextDecoration.lineThrough : null,
                        color: item.payment.anulado ? Colors.red : null,
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      item.payment.anulado ? 'Anulado' : 'Vigente',
                      style: TextStyle(
                        color: item.payment.anulado ? Colors.red : Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}
