import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../viewmodels/analytics_view_model.dart';

class ChartsPage extends StatefulWidget {
  const ChartsPage({super.key});

  @override
  State<ChartsPage> createState() => _ChartsPageState();
}

class _ChartsPageState extends State<ChartsPage> {
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_BO',
    symbol: 'Bs ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnalyticsViewModel>().loadCharts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsViewModel>(
      builder: (BuildContext context, AnalyticsViewModel viewModel, Widget? child) {
        if (viewModel.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final List<MapEntry<String, double>> paymentEntries =
            viewModel.paymentsBySubject.entries.toList();
        final List<MapEntry<String, int>> attendanceEntries =
            viewModel.attendanceByStudent.entries.take(6).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Gráficos',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Resumen visual de pagos por materia y asistencias por estudiante.',
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 20,
                runSpacing: 20,
                children: <Widget>[
                  _ChartCard(
                    title: 'Pagos por materia',
                    width: 480,
                    child: paymentEntries.isEmpty
                        ? const Center(child: Text('Sin datos de pagos'))
                        : PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 50,
                              sections: paymentEntries.asMap().entries.map((entry) {
                                final int index = entry.key;
                                final MapEntry<String, double> item = entry.value;
                                final Color color = _colors[index % _colors.length];
                                return PieChartSectionData(
                                  color: color,
                                  value: item.value <= 0 ? 1 : item.value,
                                  title: item.key,
                                  radius: 110,
                                  titleStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                  _ChartCard(
                    title: 'Asistencias por estudiante',
                    width: 640,
                    child: attendanceEntries.isEmpty
                        ? const Center(child: Text('Sin datos de asistencia'))
                        : BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: attendanceEntries
                                      .map((MapEntry<String, int> e) => e.value)
                                      .fold<int>(0, (int a, int b) => a > b ? a : b)
                                      .toDouble() +
                                  1,
                              titlesData: FlTitlesData(
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                leftTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: true, reservedSize: 30),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (double value, TitleMeta meta) {
                                      final int index = value.toInt();
                                      if (index < 0 || index >= attendanceEntries.length) {
                                        return const SizedBox.shrink();
                                      }
                                      final String name = attendanceEntries[index].key;
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          name.split(' ').first,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              gridData: const FlGridData(show: true),
                              borderData: FlBorderData(show: false),
                              barGroups: attendanceEntries.asMap().entries.map((entry) {
                                final int index = entry.key;
                                final MapEntry<String, int> item = entry.value;
                                return BarChartGroupData(
                                  x: index,
                                  barRods: <BarChartRodData>[
                                    BarChartRodData(
                                      toY: item.value.toDouble(),
                                      color: _colors[index % _colors.length],
                                      borderRadius: BorderRadius.circular(8),
                                      width: 24,
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (paymentEntries.isNotEmpty)
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: paymentEntries
                          .map(
                            (MapEntry<String, double> item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '${item.key}: ${_currencyFormat.format(item.value)}',
                              ),
                            ),
                          )
                          .toList(),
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

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.width,
    required this.child,
  });

  final String title;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 20),
              SizedBox(height: 320, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

const List<Color> _colors = <Color>[
  Color(0xFF0F4C81),
  Color(0xFFF28C28),
  Color(0xFF2E8B57),
  Color(0xFFCD5C5C),
  Color(0xFF6A5ACD),
  Color(0xFF008B8B),
];
