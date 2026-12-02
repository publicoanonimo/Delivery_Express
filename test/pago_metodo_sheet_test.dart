import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/models/metodo_pago.dart';
import 'package:proyco/widgets/pago_metodo_sheet.dart';

void main() {
  testWidgets('Elegir un metodo no inicia el pago hasta continuar', (
    tester,
  ) async {
    final calls = <MetodoPago>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PagoMetodoSheet(
            totalBolivianos: 20,
            onContinue: calls.add,
            onBack: () {},
          ),
        ),
      ),
    );
    expect(find.text('20 Bs.'), findsOneWidget);
    final button = find.byType(ElevatedButton);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    await tester.tap(find.text('Código QR'));
    await tester.pump();
    expect(calls, isEmpty);
    await tester.ensureVisible(button);
    await tester.tap(button);
    expect(calls, [MetodoPago.qr]);
  });

  testWidgets('Permite cambiar de QR a tarjeta antes de continuar', (
    tester,
  ) async {
    MetodoPago? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PagoMetodoSheet(
            totalBolivianos: 15,
            onContinue: (value) => result = value,
            onBack: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Código QR'));
    await tester.pump();
    await tester.tap(find.text('Tarjeta'));
    await tester.pump();
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    expect(result, MetodoPago.tarjeta);
  });

  testWidgets('Durante procesamiento no permite iniciar ni cambiar el metodo', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PagoMetodoSheet(
            totalBolivianos: 20,
            isLoading: true,
            onContinue: (_) => calls++,
            onBack: () => calls++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tarjeta'));
    await tester.pump();
    expect(
      tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNull,
    );
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );
    expect(calls, 0);
  });
}
