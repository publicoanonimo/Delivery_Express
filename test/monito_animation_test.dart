import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/widgets/monito_widget.dart';

void main() {
  Widget mascot({bool animate = true, bool reduced = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(child: MonitoWidget(animate: animate)),
    ),
  );

  Finder getTransform() => find
      .descendant(
        of: find.byType(MonitoWidget),
        matching: find.byType(Transform),
      )
      .first;

  testWidgets('La mascota se mueve y libera su animación al retirarse', (
    tester,
  ) async {
    await tester.pumpWidget(mascot());
    final initial = tester.widget<Transform>(getTransform()).transform.clone();
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.widget<Transform>(getTransform()).transform, isNot(initial));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reducir movimiento y animate false mantienen la imagen quieta', (
    tester,
  ) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(mascot(animate: reduced, reduced: reduced));
      final initial = tester
          .widget<Transform>(getTransform())
          .transform
          .clone();
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.widget<Transform>(getTransform()).transform, initial);
      expect(tester.binding.hasScheduledFrame, isFalse);
    }
  });
}
