import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../exceptions/app_exception.dart';
import '../models/solicitud_crear_request.dart';
import 'auth_provider.dart';
import 'crear_solicitud_draft_provider.dart';
import 'solicitud_repository_provider.dart';
import 'view_state.dart';

// Estado de creación de solicitud, contiene datos de carga, éxito y error.
class CrearSolicitudState {
  final ViewState<String> viewState;

  const CrearSolicitudState({this.viewState = const ViewStateInitial()});
}

class CrearSolicitudNotifier extends StateNotifier<CrearSolicitudState> {
  final Ref ref;
  bool _isSubmitting = false;
  final _solicitudesRegistradas = Expando<String>();

  CrearSolicitudNotifier(this.ref) : super(const CrearSolicitudState());

  // Envía la nueva solicitud al backend usando SolicitudRepository.
  // Actualiza el estado a loading, success o error según el resultado.
  Future<void> crearSolicitud(SolicitudCrearRequest request) async {
    if (_isSubmitting || _solicitudesRegistradas[request] != null) return;
    _isSubmitting = true;
    state = const CrearSolicitudState(viewState: ViewStateLoading());

    try {
      final code = await ref
          .read(solicitudRepositoryProvider)
          .crearSolicitud(request);
      _solicitudesRegistradas[request] = code;
      if (!mounted) return;
      if (ref.read(authProvider).user?.id == request.clienteId) {
        ref.read(crearSolicitudDraftProvider.notifier).clear();
      }
      state = CrearSolicitudState(viewState: ViewStateSuccess(code));
    } catch (error) {
      if (!mounted) return;
      final exception = mapException(error);
      state = CrearSolicitudState(
        viewState: ViewStateError(exception.message, errorType: exception.type),
      );
    } finally {
      _isSubmitting = false;
    }
  }
}

final crearSolicitudProvider =
    StateNotifierProvider<CrearSolicitudNotifier, CrearSolicitudState>(
      (ref) => CrearSolicitudNotifier(ref),
    );
