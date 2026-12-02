import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cliente_model.dart';
import '../models/registro_request.dart';
import '../models/user_model.dart';
import '../exceptions/app_exception.dart';
import '../repositories/auth_repository.dart';
import '../services/google_sign_in_service.dart';
import 'auth_repository_provider.dart';
import 'cliente_repository_provider.dart';
import 'google_sign_in_provider.dart';
import 'local_storage_providers.dart';
import 'registro_flow_provider.dart';
import 'request_state.dart';
import '../services/background_tasks.dart';

class AuthState {
  final RequestState status;
  final AuthUser? user;
  final String? errorMessage;
  final bool isInitialized;
  final ClienteModel? cliente;
  final String? token;

  const AuthState({
    this.status = RequestState.initial,
    this.user,
    this.errorMessage,
    this.isInitialized = false,
    this.cliente,
    this.token,
  });

  AuthState copyWith({
    RequestState? status,
    AuthUser? user,
    String? errorMessage,
    bool? isInitialized,
    ClienteModel? cliente,
    String? token,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
      isInitialized: isInitialized ?? this.isInitialized,
      cliente: cliente ?? this.cliente,
      token: token ?? this.token,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;

  AuthNotifier(this.ref) : super(const AuthState()) {
    restoreSession();
  }

  void clearTransientError() {
    state = AuthState(
      status: RequestState.initial,
      user: state.user,
      isInitialized: state.isInitialized,
      cliente: state.cliente,
      token: state.token,
    );
  }

  Future<void> restoreSession() async {
    try {
      final savedSession = await ref.read(sessionServiceProvider).readSession();
      if (savedSession == null) {
        state = const AuthState(isInitialized: true);
        return;
      }
      if (savedSession.token.trim().isEmpty) {
        await ref.read(sessionServiceProvider).clearSession();
        state = const AuthState(isInitialized: true);
        return;
      }

      state = AuthState(
        status: RequestState.success,
        user: AuthUser(
          id: int.tryParse(savedSession.clienteId) ?? 0,
          name: savedSession.nombreCliente,
          email: savedSession.correoCliente,
        ),
        isInitialized: true,
        cliente: savedSession.cliente,
        token: savedSession.token,
      );
      await _registerPackageStatusTask();
    } catch (error) {
      state = AuthState(
        status: RequestState.error,
        errorMessage: error.toString(),
        isInitialized: true,
      );
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(status: RequestState.loading, errorMessage: null);
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .login(email, password);
      final cliente =
          result.cliente ??
          ClienteModel(
            nombreCompleto: result.user.name,
            correo: result.user.email,
            telefono: '',
            ci: '',
            ciudad: '',
            direccion: '',
            perfilCompleto: false,
          );
      state = state.copyWith(
        status: RequestState.success,
        user: result.user,
        isInitialized: true,
        cliente: cliente,
        token: result.token,
      );
      await _registerPackageStatusTask();
    } catch (error) {
      state = state.copyWith(
        status: RequestState.error,
        errorMessage: error.toString(),
      );
    }
  }

  Future<GoogleIdentity?> loginConGoogle() async {
    if (kDebugMode) {
      debugPrint('[Auth][Google] flujo iniciado');
    }
    ref.read(registroFlowProvider.notifier).limpiar();
    state = state.copyWith(status: RequestState.loading, errorMessage: null);
    try {
      final identity = await ref
          .read(googleSignInServiceProvider)
          .obtenerCuentaDeGoogle();
      if (identity == null) {
        state = state.copyWith(status: RequestState.initial);
        return null;
      }

      final AuthResult result;
      try {
        result = await ref
            .read(authRepositoryProvider)
            .loginConGoogle(identity.idToken, email: identity.email);
      } on GoogleAccountNotRegisteredException catch (error) {
        final password = GoogleSignInService.generarPasswordDesdeGoogleSub(
          error.googleSub,
        );
        ref
            .read(registroFlowProvider.notifier)
            .guardarCredenciales(
              email: error.email,
              password: password,
              passwordConfirmation: password,
            );
        state = const AuthState(
          status: RequestState.initial,
          isInitialized: true,
        );
        return identity;
      }

      final cliente =
          result.cliente ??
          ClienteModel(
            nombreCompleto: result.user.name,
            correo: result.user.email,
            telefono: '',
            ci: '',
            ciudad: '',
            direccion: '',
            perfilCompleto: false,
          );
      state = state.copyWith(
        status: RequestState.success,
        user: result.user,
        isInitialized: true,
        cliente: cliente,
        token: result.token,
      );
      await _registerPackageStatusTask();
      return identity;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[Auth][Google] autenticación rechazada');
      }
      state = state.copyWith(
        status: RequestState.error,
        errorMessage: error.toString(),
      );
      return null;
    }
  }

  Future<void> registrar(RegistroRequest request) async {
    state = state.copyWith(status: RequestState.loading, errorMessage: null);
    try {
      final result = await ref.read(authRepositoryProvider).registrar(request);
      if (kDebugMode) {
        debugPrint('[Auth][Registro] usuario registrado');
      }
      final cliente =
          result.cliente ??
          ClienteModel(
            nombreCompleto: result.user.name,
            correo: result.user.email,
            telefono: '',
            ci: '',
            ciudad: '',
            direccion: '',
            perfilCompleto: false,
          );
      state = state.copyWith(
        status: RequestState.success,
        user: result.user,
        isInitialized: true,
        cliente: cliente,
        token: result.token,
      );
      await _registerPackageStatusTask();
    } catch (error) {
      state = state.copyWith(
        status: RequestState.error,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> completarLoginGoogle(AuthResult result) async {
    final cliente =
        result.cliente ??
        ClienteModel(
          nombreCompleto: result.user.name,
          correo: result.user.email,
          telefono: '',
          ci: '',
          ciudad: '',
          direccion: '',
          perfilCompleto: false,
        );

    state = state.copyWith(
      status: RequestState.success,
      user: result.user,
      isInitialized: true,
      cliente: cliente,
      token: result.token,
    );
    await _registerPackageStatusTask();
  }

  Future<void> actualizarPerfilCliente({
    required String name,
    required String numeroCarnet,
    required String telefono,
    required String direccion,
  }) async {
    final user = state.user;
    if (user == null || user.id <= 0) {
      state = state.copyWith(
        status: RequestState.error,
        errorMessage: 'No se pudo identificar al cliente.',
      );
      return;
    }

    state = state.copyWith(status: RequestState.loading, errorMessage: null);
    try {
      final cliente = await ref
          .read(clienteRepositoryProvider)
          .actualizarPerfilCliente(
            user.id.toString(),
            name: name,
            numeroCarnet: numeroCarnet,
            telefono: telefono,
            direccion: direccion,
          );
      final session = await ref.read(sessionServiceProvider).readSession();
      await ref
          .read(sessionServiceProvider)
          .saveSession(
            clienteId: user.id.toString(),
            token: session?.token,
            nombreCliente: cliente.nombreCompleto,
            correoCliente: user.email,
            cliente: cliente,
          );
      state = state.copyWith(
        status: RequestState.success,
        user: AuthUser(
          id: user.id,
          name: cliente.nombreCompleto,
          email: user.email,
        ),
        cliente: cliente,
      );
    } catch (error) {
      state = state.copyWith(
        status: RequestState.error,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> _registerPackageStatusTask() async {
    try {
      await registerPackageStatusTask();
    } catch (_) {
      // El acceso no debe depender de que el sistema acepte el scheduler.
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    await cancelBackgroundTasks();
    state = const AuthState(isInitialized: true);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref),
);
