import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/widgets/dashboard_status.dart';
import 'package:proyco/widgets/status_filter_bar.dart';

void main() {
  testWidgets('Filters keep the panel icon colors and still select a state', (
    tester,
  ) async {
    var selected = DashboardStatus.activas.name;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => StatusFilterBar(
              selectedKey: selected,
              onChanged: (value) => setState(() => selected = value),
              options: [
                for (final status in DashboardStatus.values)
                  StatusFilterOption(
                    value: status.name,
                    label: status.label,
                    icon: status.icon,
                    color: status.cardAccent,
                    count: '3',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    for (final status in DashboardStatus.values) {
      expect(
        tester.widget<Icon>(find.byIcon(status.icon)).color,
        status.cardAccent,
      );
    }
    await tester.tap(find.byIcon(DashboardStatus.reparto.icon));
    await tester.pumpAndSettle();
    expect(selected, DashboardStatus.reparto.name);
    expect(tester.takeException(), isNull);
  });
}
