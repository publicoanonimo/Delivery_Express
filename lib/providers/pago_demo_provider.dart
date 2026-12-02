import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pago_qr_demo.dart';
import '../repositories/pago_demo_repository.dart';

final pagoDemoRepositoryProvider = Provider<PagoDemoRepository>(
  (ref) => PagoDemoRepositoryLocal(),
);
final pagoDemoProvider = StateNotifierProvider.autoDispose
    .family<PagoDemoNotifier, PagoDemoState, num>(
      (ref, monto) =>
          PagoDemoNotifier(ref.watch(pagoDemoRepositoryProvider), monto),
    );

class PagoDemoState {
  final AsyncValue<PagoQrDemo> qr;
  final bool verificando;
  final bool verificado;
  final String? error;
  const PagoDemoState({
    this.qr = const AsyncLoading(),
    this.verificando = false,
    this.verificado = false,
    this.error,
  });
}

class PagoDemoNotifier extends StateNotifier<PagoDemoState> {
  final PagoDemoRepository repository;
  PagoDemoNotifier(this.repository, num monto) : super(const PagoDemoState()) {
    _generar(monto);
  }

  Future<void> _generar(num monto) async {
    try {
      final pago = await repository.generarQr(monto);
      if (mounted) state = PagoDemoState(qr: AsyncData(pago));
    } catch (error, stack) {
      if (mounted) state = PagoDemoState(qr: AsyncError(error, stack));
    }
  }

  Future<bool> verificar() async {
    final pago = state.qr.asData?.value;
    if (pago == null || state.verificando || state.verificado) return false;
    state = PagoDemoState(qr: state.qr, verificando: true);
    try {
      final verificado = await repository.verificar(pago);
      if (mounted) {
        state = PagoDemoState(
          qr: AsyncData(pago),
          verificado: verificado,
          error: verificado
              ? null
              : 'No se pudo verificar el pago de prueba. Intenta de nuevo.',
        );
      }
      return mounted && verificado;
    } catch (_) {
      if (mounted) {
        state = PagoDemoState(
          qr: AsyncData(pago),
          error: 'No se pudo verificar el pago de prueba. Intenta de nuevo.',
        );
      }
      return false;
    }
  }
}
