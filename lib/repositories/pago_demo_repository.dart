import '../models/pago_qr_demo.dart';

abstract class PagoDemoRepository {
  Future<PagoQrDemo> generarQr(num montoBolivianos);
  Future<bool> verificar(PagoQrDemo pago);
}

/// Local preview only. No bank request or payment status is sent to the backend.
class PagoDemoRepositoryLocal implements PagoDemoRepository {
  @override
  Future<PagoQrDemo> generarQr(num montoBolivianos) async {
    if (montoBolivianos <= 0) {
      throw ArgumentError('La tarifa debe ser mayor que cero.');
    }
    final referencia = 'DEMO-${DateTime.now().microsecondsSinceEpoch}';
    return PagoQrDemo(
      referencia: referencia,
      montoBolivianos: montoBolivianos,
      contenidoQr: Uri(
        scheme: 'proyco-demo',
        host: 'pago',
        queryParameters: {
          'referencia': referencia,
          'monto': '$montoBolivianos',
          'moneda': 'BOB',
        },
      ).toString(),
    );
  }

  @override
  Future<bool> verificar(PagoQrDemo pago) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return pago.montoBolivianos > 0 && pago.referencia.startsWith('DEMO-');
  }
}
