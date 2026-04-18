import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const List<({String title, IconData icon})> items =
      <({String title, IconData icon})>[
        (title: 'Estudiantes', icon: Icons.people_alt_outlined),
        (title: 'Registrar pagos', icon: Icons.payments_outlined),
        (title: 'Consultar pagos', icon: Icons.receipt_long_outlined),
        (title: 'Registrar asistencia', icon: Icons.fact_check_outlined),
        (
          title: 'Registrar asistencia rápida',
          icon: Icons.qr_code_scanner_outlined,
        ),
        (title: 'Consultar asistencia', icon: Icons.history_edu_outlined),
        (title: 'Gráficos', icon: Icons.bar_chart_outlined),
      ];

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'ISTIME Asistencia',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Control de estudiantes, pagos y asistencia',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (BuildContext context, int index) {
                  final ({String title, IconData icon}) item = items[index];
                  return ListTile(
                    leading: Icon(item.icon),
                    title: Text(item.title),
                    selected: selectedIndex == index,
                    onTap: () {
                      Navigator.of(context).pop();
                      onDestinationSelected(index);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
