import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../exceptions/app_exception.dart';
import '../models/cliente_model.dart';
import '../models/resumen_solicitudes_model.dart';
import '../models/solicitud_model.dart';
import '../repositories/solicitud_repository.dart';
import 'auth_provider.dart';
import 'solicitud_repository_provider.dart';
import 'notification_provider.dart';
import 'view_state.dart';

class ClientePanelData {
  final ClienteModel cliente;
  final ResumenSolicitudesModel resumen;
  final List<SolicitudModel> historial;
  final String? resumenError;
  final String? historialError;

  const ClientePanelData({
    required this.cliente,
    required this.resumen,
    required this.historial,
    this.resumenError,
    this.historialError,
  });
}

class ClientePanelState {
  final ViewState<ClientePanelData> viewState;
  final DateTime? lastVerificationAt;

  const ClientePanelState({
    this.viewState = const ViewStateInitial(),
    this.lastVerificationAt,
  });
}

class ClientePanelNotifier extends StateNotifier<ClientePanelState> {
  final Ref ref;
  int _requestVersion = 0;

  ClientePanelNotifier(this.ref) : super(const ClientePanelState());

  void reset() {
    _requestVersion++;
    state = const ClientePanelState();
  }

  Future<void> cargarDatos(String clienteId) async {
    if (clienteId.isEmpty) return;
    final requestVersion = ++_requestVersion;
    state = const ClientePanelState(viewState: ViewStateLoading());

    try {
      final apiUser = ref.read(authProvider).user;
      final response = await ref
          .read(solicitudRepositoryProvider)
          .obtenerSolicitudesCliente(clienteId);
      if (requestVersion != _requestVersion) return;
      final historial = response.solicitudes;
      final authenticatedCliente = ref.read(authProvider).cliente;
      try {
        await ref
            .read(notificationServiceProvider)
            .verificarCambios(clienteId, historial);
        ref.invalidate(notificationHistoryProvider(clienteId));
      } catch (_) {
        // Los datos de la API deben mostrarse aunque fallen las notificaciones.
      }
      if (requestVersion != _requestVersion) return;
      final cliente = ClienteModel(
        nombreCompleto: response.cliente.nombreCompleto.trim().isNotEmpty
            ? response.cliente.nombreCompleto.trim()
            : authenticatedCliente?.nombreCompleto.trim().isNotEmpty == true
            ? authenticatedCliente!.nombreCompleto.trim()
            : response.clienteNombre.isNotEmpty
            ? response.clienteNombre
            : apiUser?.name ?? 'Cliente',
        correo: response.cliente.correo.isNotEmpty
            ? response.cliente.correo
            : response.clienteEmail.isNotEmpty
            ? response.clienteEmail
            : apiUser?.email ?? '',
        telefono: response.cliente.telefono.isNotEmpty
            ? response.cliente.telefono
            : authenticatedCliente?.telefono ?? '',
        ci: response.cliente.numeroCarnet?.isNotEmpty == true
            ? response.cliente.numeroCarnet!
            : authenticatedCliente?.numeroCarnet?.isNotEmpty == true
            ? authenticatedCliente!.numeroCarnet!
            : response.clienteCodigo,
        ciudad: response.cliente.ciudad,
        direccion: response.cliente.direccion.isNotEmpty
            ? response.cliente.direccion
            : authenticatedCliente?.direccion ?? '',
      );
      final categorias = historial
          .map((item) => SolicitudEstadoMapping.categoria(item.estado))
          .toList();
      final pendientes = categorias
          .where((item) => item == EstadoSolicitud.solicitudEnviada)
          .length;
      final enTransito = categorias
          .where(
            (item) =>
                item == EstadoSolicitud.almacen ||
                item == EstadoSolicitud.transito ||
                item == EstadoSolicitud.recibido,
          )
          .length;
      final enReparto = categorias
          .where(
            (item) =>
                item == EstadoSolicitud.cartero ||
                item == EstadoSolicitud.ventanilla,
          )
          .length;
      final canceladas = categorias
          .where(
            (item) =>
                item == EstadoSolicitud.cancelado ||
                item == EstadoSolicitud.devolucion,
          )
          .length;
      final entregadas = categorias
          .where((item) => item == EstadoSolicitud.entregado)
          .length;
      final otros = categorias
          .where((item) => item == EstadoSolicitud.desconocido)
          .length;
      final resumen = ResumenSolicitudesModel(
        activas: pendientes + enTransito + enReparto,
        pendientes: pendientes,
        enTransito: enTransito,
        enReparto: enReparto,
        entregadas: entregadas,
        canceladas: canceladas,
        otros: otros,
        eficiencia: historial.isEmpty ? 0 : 0,
      );

      state = ClientePanelState(
        viewState: ViewStateSuccess(
          ClientePanelData(
            cliente: cliente,
            resumen: resumen,
            historial: historial,
          ),
        ),
        lastVerificationAt: DateTime.now(),
      );
    } catch (error) {
      if (requestVersion != _requestVersion) return;
      final exception = mapException(error);
      state = ClientePanelState(
        viewState: ViewStateError(exception.message, errorType: exception.type),
        lastVerificationAt: DateTime.now(),
      );
    }
  }

  Future<void> verificarEstadosPaquetes(String clienteId) async {
    if (clienteId.isEmpty) return;
    final solicitudes = await ref
        .read(solicitudRepositoryProvider)
        .obtenerTodasSolicitudesCliente(clienteId);
    await ref
        .read(notificationServiceProvider)
        .verificarCambios(clienteId, solicitudes, requestPermission: false);
    ref.invalidate(notificationHistoryProvider(clienteId));
  }
}

final clientePanelProvider =
    StateNotifierProvider<ClientePanelNotifier, ClientePanelState>(
      (ref) => ClientePanelNotifier(ref),
    );
