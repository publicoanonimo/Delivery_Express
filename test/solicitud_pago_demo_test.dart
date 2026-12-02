import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/models/pago_qr_demo.dart';
import 'package:proyco/models/solicitud_crear_request.dart';
import 'package:proyco/providers/pago_demo_provider.dart';
import 'package:proyco/repositories/pago_demo_repository.dart';
import 'package:proyco/screens/crear_solicitud_screen.dart';
import 'package:proyco/widgets/monito_widget.dart';

const request = SolicitudCrearRequest(
  clienteId: 701,
  origen: 'La Paz',
  destinoId: 1,
  destinoNombre: 'Tarija',
  peso: 1,
  cantidad: 1,
  contenido: 'Documentos',
  nombreRemitente: 'Ana Perez',
  carnet: '1234567',
  telefonoRemitente: '70000000',
  nombreDestinatario: 'Juan Perez',
  telefonoDestinatario: '71111111',
  direccionRecojo: 'Calle Origen',
  direccionEntrega: 'Calle Destino',
);

class _Repository implements PagoDemoRepository {
  final verification = Completer<bool>();
  int generated = 0;
  int checks = 0;
  @override
  Future<PagoQrDemo> generarQr(num montoBolivianos) async {
    generated++;
    return PagoQrDemo(
      referencia: 'DEMO-1',
      montoBolivianos: montoBolivianos,
      contenidoQr: 'proyco-demo://pago?monto=$montoBolivianos',
    );
  }

  @override
  Future<bool> verificar(PagoQrDemo pago) {
    checks++;
    return verification.future;
  }
}

Future<void> _open(
  WidgetTester tester,
  _Repository repository,
  VoidCallback confirm, {
  num? tarifa = 20,
}) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [pagoDemoRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        home: Scaffold(
          body: SolicitudConfirmacionSheet(
            request: request,
            tarifa: tarifa,
            modalidadNombre: 'Puerta a Puerta',
            onVerified: confirm,
            onCancel: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('La confirmación y el QR conservan los centavos de la API', (
    tester,
  ) async {
    final repo = _Repository();
    await _open(tester, repo, () {}, tarifa: 25.75);
    expect(find.text('25.75 Bs.'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Código QR de pago simulado de 25.75 bolivianos'),
      findsOneWidget,
    );
  });

  testWidgets('Verificar registra una vez tras completar la simulación', (
    tester,
  ) async {
    final repo = _Repository();
    var confirmed = 0;
    await _open(tester, repo, () => confirmed++);
    expect(find.byType(MonitoWidget), findsNothing);
    expect(find.text('20 Bs.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('TOTAL A PAGAR:')).dy,
      lessThan(tester.getTopLeft(find.text('Verifica tu Solicitud')).dy),
    );
    expect(
      find.bySemanticsLabel('Código QR de pago simulado de 20 bolivianos'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Verificar pago'));
    await tester.tap(find.text('Verificar pago'));
    await tester.pump();
    expect(find.text('Verificando pago...'), findsOneWidget);
    expect(confirmed, 0);
    await tester.tap(find.text('Verificando pago...'));
    expect(repo.checks, 1);
    repo.verification.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Confirmar solicitud'), findsNothing);
    expect(confirmed, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Failed verification never enables creation', (tester) async {
    final repo = _Repository();
    var confirmed = 0;
    await _open(tester, repo, () => confirmed++);
    await tester.ensureVisible(find.text('Verificar pago'));
    await tester.tap(find.text('Verificar pago'));
    repo.verification.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Confirmar solicitud'), findsNothing);
    expect(
      find.text('No se pudo verificar el pago de prueba. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect(confirmed, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('No QR or verification is available without a tariff', (
    tester,
  ) async {
    final repo = _Repository();
    await _open(tester, repo, () => fail('Should not create'), tarifa: null);
    expect(repo.generated, 0);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Verificar pago'),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Closing the sheet during verification does not update disposed state',
    (tester) async {
      final repo = _Repository();
      await _open(tester, repo, () => fail('Should not create'));
      await tester.ensureVisible(find.text('Verificar pago'));
      await tester.tap(find.text('Verificar pago'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      repo.verification.complete(true);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test('Demo QR encodes the amount and currency without a bank URL', () async {
    final pago = await PagoDemoRepositoryLocal().generarQr(20);
    final uri = Uri.parse(pago.contenidoQr);
    expect(uri.scheme, 'proyco-demo');
    expect(uri.queryParameters['monto'], '20');
    expect(uri.queryParameters['moneda'], 'BOB');
    expect(pago.referencia, startsWith('DEMO-'));
  });
}
