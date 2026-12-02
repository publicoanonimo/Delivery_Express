import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/widgets/client_page_layout.dart';
import 'package:proyco/widgets/client_top_bar.dart';

void main() {
  testWidgets(
    'Header stays fixed and content scrolls into the surrounding gap',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClientPageLayout(
              header: ClientTopBar(
                displayName: 'Prueba',
                notificationCount: 0,
                onOpenDrawer: () {},
                onOpenClientDataCard: () {},
                onShowNotifications: () {},
              ),
              child: Builder(
                builder: (context) => ListView(
                  padding: EdgeInsets.only(
                    top: ClientPageLayout.topInsetOf(context),
                  ),
                  children: List.generate(
                    20,
                    (i) => SizedBox(
                      key: ValueKey('item-$i'),
                      height: 80,
                      child: Text('Fila $i'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final header = tester.getRect(find.byType(ClientTopBar));
      final first = tester.getTopLeft(find.byKey(const ValueKey('item-0')));
      expect(first.dy, ClientPageLayout.headerExtent);
      await tester.drag(find.byType(ListView), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(ClientTopBar)), header);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('item-0'))).dy,
        lessThan(first.dy),
      );
      // The surrounding margin lets gestures reach the scrollable beneath it.
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      final before = scroll.position.pixels;
      await tester.dragFrom(const Offset(5, 90), const Offset(0, -30));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(before));
      expect(tester.takeException(), isNull);
    },
  );
}
