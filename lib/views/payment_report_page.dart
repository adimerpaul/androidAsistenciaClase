import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/payment_report_item.dart';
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
  });

  final List<PaymentReportItem> items;
  final DateFormat dateFormat;
  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('No hay pagos registrados para esa semana.');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columns: const <DataColumn>[
          DataColumn(label: Text('ID')),
          DataColumn(label: Text('Fecha pago')),
          DataColumn(label: Text('Descripción')),
          DataColumn(label: Text('Estudiante')),
          DataColumn(label: Text('Monto')),
        ],
        rows: items
            .map(
              (PaymentReportItem item) => DataRow(
                cells: <DataCell>[
                  DataCell(Text('${item.payment.id ?? ''}')),
                  DataCell(Text(dateFormat.format(item.payment.fechaPago))),
                  DataCell(Text(item.payment.descripcion)),
                  DataCell(Text(item.student.nombreCompleto)),
                  DataCell(Text(currencyFormat.format(item.payment.monto))),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}
