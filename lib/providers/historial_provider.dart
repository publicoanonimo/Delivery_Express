import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../exceptions/app_exception.dart';
import '../models/solicitud_model.dart';
import '../services/historial_cache_service.dart';
import 'local_storage_providers.dart';
import 'solicitud_repository_provider.dart';
import 'view_state.dart';

// Estado del historial de solicitudes. Contiene lista, carga y error.
class HistorialState {
  final ViewState<List<SolicitudModel>> viewState;
  final bool isOfflineCache;
  final DateTime? cacheUpdatedAt;
  final int currentPage;
  final bool hasNextPage;
  final bool isLoadingMore;

  const HistorialState({
    this.viewState = const ViewStateInitial(),
    this.isOfflineCache = false,
    this.cacheUpdatedAt,
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isLoadingMore = false,
  });
}

class HistorialNotifier extends StateNotifier<HistorialState> {
  final Ref ref;
  int _requestVersion = 0;

  HistorialNotifier(this.ref) : super(const HistorialState());

  void reset() {
    _requestVersion++;
    state = const HistorialState();
  }

  // Carga el historial de solicitudes desde la API.
  // Cada vez que se invoca, actualiza el estado del provider.
  Future<void> loadHistorial(String clienteId) async {
    if (clienteId.isEmpty) return;
    if (state.viewState is ViewStateLoading<List<SolicitudModel>>) return;

    final requestVersion = ++_requestVersion;
    state = const HistorialState(viewState: ViewStateLoading());

    try {
      final page = await ref
          .read(solicitudRepositoryProvider)
          .obtenerSolicitudesCliente(clienteId);
      if (requestVersion != _requestVersion) return;
      final solicitudes = page.solicitudes;
      // Un fallo de almacenamiento no debe ocultar los datos obtenidos en línea.
      try {
        await ref
            .read(historialCacheServiceProvider)
            .save(clienteId, solicitudes);
      } catch (_) {
        // La próxima actualización correcta intentará renovar la caché.
      }
      state = solicitudes.isEmpty
          ? HistorialState(
              viewState: const ViewStateEmpty(),
              currentPage: page.currentPage,
              hasNextPage: page.hasNextPage,
            )
          : HistorialState(
              viewState: ViewStateSuccess(solicitudes),
              currentPage: page.currentPage,
              hasNextPage: page.hasNextPage,
            );
    } catch (error) {
      CachedHistorial? cachedHistorial;
      try {
        cachedHistorial = await ref
            .read(historialCacheServiceProvider)
            .read(clienteId);
      } catch (_) {
        // Conserva el error original del repositorio si el almacenamiento local no está disponible.
      }
      if (cachedHistorial != null) {
        state = HistorialState(
          viewState: ViewStateSuccess(cachedHistorial.solicitudes),
          isOfflineCache: true,
          cacheUpdatedAt: cachedHistorial.updatedAt,
        );
        return;
      }
      final exception = mapException(error);
      state = HistorialState(
        viewState: ViewStateError(exception.message, errorType: exception.type),
      );
    }
  }

  Future<void> loadMore(String clienteId) async {
    if (clienteId.isEmpty) return;
    if (state.isLoadingMore || !state.hasNextPage) return;
    final current = state.viewState;
    if (current is! ViewStateSuccess<List<SolicitudModel>>) return;

    state = HistorialState(
      viewState: current,
      isOfflineCache: state.isOfflineCache,
      cacheUpdatedAt: state.cacheUpdatedAt,
      currentPage: state.currentPage,
      hasNextPage: state.hasNextPage,
      isLoadingMore: true,
    );
    final requestVersion = _requestVersion;
    try {
      final page = await ref
          .read(solicitudRepositoryProvider)
          .obtenerSolicitudesCliente(clienteId, page: state.currentPage + 1);
      if (requestVersion != _requestVersion) return;
      final combined = [...current.data, ...page.solicitudes];
      await ref.read(historialCacheServiceProvider).save(clienteId, combined);
      state = HistorialState(
        viewState: ViewStateSuccess(combined),
        currentPage: page.currentPage,
        hasNextPage: page.hasNextPage,
      );
    } catch (error) {
      state = HistorialState(
        viewState: current,
        isOfflineCache: state.isOfflineCache,
        cacheUpdatedAt: state.cacheUpdatedAt,
        currentPage: state.currentPage,
        hasNextPage: state.hasNextPage,
      );
    }
  }
}

final historialProvider =
    StateNotifierProvider<HistorialNotifier, HistorialState>(
      (ref) => HistorialNotifier(ref),
    );
