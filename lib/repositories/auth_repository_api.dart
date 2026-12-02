import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/user_model.dart';
import '../models/cliente_model.dart';
import '../models/registro_request.dart';
import '../services/api_http_client.dart';
import '../services/google_sign_in_service.dart';
import '../services/session_service.dart';
import 'auth_repository.dart';

/// Implementación real de autenticación para la API de Delivery Express.
class AuthRepositoryApi implements AuthRepository {
  final String baseUrl;
  final SessionService sessionService;
  final http.Client client;

  AuthRepositoryApi({
    required this.baseUrl,
    required this.sessionService,
    http.Client? client,
  }) : client =
           client ??
           createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);

  // ADVERTENCIA: estos tokens de integración quedan embebidos en el build
  // de la app. Para producción real, se recomienda mover estas llamadas a
  // un backend intermediario propio que oculte estas credenciales del cliente final.
  // Ver conversación con el equipo de backend sobre este punto.

  Future<Map<String, String>> _headers({
    required String integrationToken,
  }) async {
    return {
      'Authorization': 'Bearer $integrationToken',
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
  }

  AuthUser _buildUserFromResponse(
    Map<String, dynamic> payload,
    String fallbackEmail,
    String token,
  ) {
    final data = payload['data'];
    final dataMap = data is Map<String, dynamic> ? data : null;
    final userPayload = payload['user'] is Map<String, dynamic>
        ? payload['user'] as Map<String, dynamic>
        : null;
    final nestedUser = dataMap?['user'] is Map<String, dynamic>
        ? dataMap!['user'] as Map<String, dynamic>
        : null;
    final legacyUserPayload = payload['usuario'] is Map<String, dynamic>
        ? payload['usuario'] as Map<String, dynamic>
        : dataMap?['usuario'] is Map<String, dynamic>
        ? dataMap!['usuario'] as Map<String, dynamic>
        : null;
    final clientePayload = payload['cliente'] is Map<String, dynamic>
        ? payload['cliente'] as Map<String, dynamic>
        : null;
    final nestedCliente =
        dataMap != null && dataMap['cliente'] is Map<String, dynamic>
        ? dataMap['cliente'] as Map<String, dynamic>
        : null;
    final profile =
        clientePayload ??
        nestedCliente ??
        userPayload ??
        nestedUser ??
        legacyUserPayload ??
        dataMap;
    dynamic read(Map<String, dynamic>? source, String key) =>
        source == null ? null : source[key];
    // El ID de cliente puede ser distinto del ID de la cuenta de usuario.
    final directId =
        read(clientePayload, 'id') ??
        read(nestedCliente, 'id') ??
        read(userPayload, 'cliente_id') ??
        read(nestedUser, 'cliente_id') ??
        payload['cliente_id'] ??
        read(profile, 'id') ??
        payload['id'];
    final parsedDirectId = int.tryParse('$directId') ?? 0;
    final parsedId = parsedDirectId > 0
        ? parsedDirectId
        : _clientIdFromToken(token);
    final name =
        read(profile, 'name') ??
        read(profile, 'nombreCompleto') ??
        read(profile, 'nombre_completo') ??
        read(profile, 'full_name') ??
        read(profile, 'nombre') ??
        payload['name'] ??
        payload['nombreCompleto'] ??
        payload['nombre_completo'] ??
        'Cliente';
    final resolvedEmail =
        read(profile, 'email') ??
        read(profile, 'correo') ??
        payload['email'] ??
        payload['correo'] ??
        fallbackEmail;
    return AuthUser(
      id: parsedId,
      name: name.toString().trim(),
      email: resolvedEmail.toString().trim(),
    );
  }

  int _clientIdFromToken(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return 0;
    try {
      final decoded = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return int.tryParse('${decoded['sub']}') ?? 0;
    } on FormatException {
      return 0;
    } on TypeError {
      return 0;
    }
  }

  String _tokenFromPayload(Map<String, dynamic> payload) {
    final data = payload['data'];
    final dataMap = data is Map<String, dynamic> ? data : null;
    return (payload['access_token'] ??
            payload['token'] ??
            dataMap?['access_token'] ??
            dataMap?['token'] ??
            '')
        .toString()
        .trim();
  }

  String _localizedMessage(dynamic message, String fallback) {
    final value = message?.toString().trim() ?? '';
    if (value.isEmpty) return fallback;

    const translations = {
      'The email has already been taken.':
          'El correo electrónico ya está registrado.',
      'The email field is required.': 'El correo electrónico es obligatorio.',
      'The password field is required.': 'La contraseña es obligatoria.',
      'The password is incorrect.': 'La contraseña es incorrecta.',
      'The provided credentials are incorrect.':
          'El correo o la contraseña son incorrectos.',
      'Unauthenticated.': 'La sesión no es válida. Inicia sesión nuevamente.',
    };
    return translations[value] ?? value;
  }

  ClienteModel _clienteFromPayload(
    Map<String, dynamic> payload,
    AuthUser user,
  ) {
    final data = payload['data'];
    final dataMap = data is Map<String, dynamic> ? data : null;
    final raw = payload['cliente'] is Map<String, dynamic>
        ? payload['cliente'] as Map<String, dynamic>
        : dataMap?['cliente'] is Map<String, dynamic>
        ? dataMap!['cliente'] as Map<String, dynamic>
        : <String, dynamic>{};
    final userPayload = payload['user'] is Map<String, dynamic>
        ? payload['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    return ClienteModel.fromJson({
      ...userPayload,
      ...raw,
      'nombreCompleto': raw['nombreCompleto'] ?? raw['nombre'] ?? user.name,
      'correo': raw['correo'] ?? raw['email'] ?? user.email,
    });
  }

  @override
  Future<AuthResult> login(String email, String password) async {
    try {
      final response = await client.post(
        Uri.parse(ApiConfig.endpoint(baseUrl, ApiConfig.clientesLoginPath)),
        headers: await _headers(integrationToken: ApiConfig.clientesLoginToken),
        body: jsonEncode({
          'email': email,
          'password': password,
          'device_name': 'Delivery Express',
        }),
      );

      if (kDebugMode) {
        debugPrint('[AuthRepositoryApi.login] estado=${response.statusCode}');
      }

      Map<String, dynamic> payload = <String, dynamic>{};
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        } else if (decoded is Map) {
          payload = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        payload = <String, dynamic>{};
      }

      if (response.statusCode == 200) {
        final token = _tokenFromPayload(payload);
        if (token.isEmpty) {
          throw const ServerException(
            'El servidor no devolvió un token de sesión.',
          );
        }
        final user = _buildUserFromResponse(payload, email, token);
        if (user.id == 0) {
          throw const ServerException(
            'No se pudo identificar al cliente autenticado.',
          );
        }

        final cliente = _clienteFromPayload(payload, user);
        await sessionService.saveSession(
          clienteId: user.id.toString(),
          token: token,
          nombreCliente: user.name,
          correoCliente: user.email,
          cliente: cliente,
        );

        return AuthResult(user: user, token: token, cliente: cliente);
      }

      if (response.statusCode == 401 || response.statusCode == 422) {
        throw ValidationException(
          _localizedMessage(
            payload['message'],
            'El usuario no está registrado. Complete sus datos.',
          ),
        );
      }

      if (response.statusCode >= 500) {
        throw const ServerException();
      }

      throw ValidationException(
        _localizedMessage(payload['message'], 'No se pudo iniciar sesión'),
      );
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } catch (error) {
      if (error is AppException) rethrow;
      throw UnknownException(error.toString());
    }
  }

  Future<Map<String, dynamic>?> verificarIdTokenConGoogle(
    String idToken,
  ) async {
    final url = Uri.parse(
      ApiConfig.googleTokenInfoUrl,
    ).replace(queryParameters: {'id_token': idToken});
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['aud'] == ApiConfig.googleServerClientId) {
          return data;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Login con Google implementado sin backend propio ni Firebase:
  // verificamos el id_token directamente contra el endpoint público
  // de Google (oauth2.googleapis.com/tokeninfo), y reutilizamos
  // login tradicional de Correos Bolivia con una contraseña
  // determinística generada desde el ID de Google (nunca vista por el usuario).
  // Prueba la derivación actual y la histórica antes de iniciar el registro.
  @override
  Future<AuthResult> loginConGoogle(String idToken, {String? email}) async {
    final payload = await verificarIdTokenConGoogle(idToken);
    if (payload == null) {
      throw const ValidationException(
        'No pudimos verificar tu cuenta de Google, intenta de nuevo',
      );
    }

    final resolvedEmail = payload['email']?.toString() ?? email?.trim() ?? '';
    if (resolvedEmail.isEmpty) {
      throw const ValidationException(
        'No pudimos verificar tu cuenta de Google, intenta de nuevo',
      );
    }

    final googleSub = payload['sub']?.toString() ?? '';
    if (googleSub.isEmpty) {
      throw const ValidationException(
        'No pudimos verificar tu cuenta de Google, intenta de nuevo',
      );
    }

    final passwords = {
      GoogleSignInService.generarPasswordDesdeGoogleSub(googleSub),
      GoogleSignInService.generarPasswordLegadaDesdeGoogleSub(googleSub),
    };
    ValidationException? lastLoginError;
    for (final password in passwords) {
      try {
        return await login(resolvedEmail, password);
      } on ValidationException catch (error) {
        lastLoginError = error;
      }
    }

    throw GoogleAccountNotRegisteredException(
      lastLoginError?.message ?? 'El usuario no está registrado.',
      email: resolvedEmail,
      googleSub: googleSub,
    );
  }

  @override
  Future<AuthResult> registrar(RegistroRequest request) async {
    try {
      final response = await client.post(
        Uri.parse(ApiConfig.endpoint(baseUrl, ApiConfig.clientesRegistroPath)),
        headers: await _headers(
          integrationToken: ApiConfig.clientesRegistroToken,
        ),
        body: jsonEncode({...request.toJson()}),
      );

      final payload = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final token = _tokenFromPayload(payload);
        if (token.isEmpty) {
          throw const ServerException(
            'El servidor no devolvió un token de sesión.',
          );
        }
        final user = _buildUserFromResponse(payload, request.email, token);
        final resolvedUser = AuthUser(
          id: user.id,
          name: user.name == 'Cliente' ? request.name : user.name,
          email: user.email == request.email ? request.email : user.email,
        );
        if (resolvedUser.id == 0) {
          throw const ServerException(
            'No se pudo identificar al cliente registrado.',
          );
        }

        final cliente = _clienteFromPayload(payload, resolvedUser);
        await sessionService.saveSession(
          clienteId: resolvedUser.id.toString(),
          token: token,
          nombreCliente: resolvedUser.name,
          correoCliente: resolvedUser.email,
          cliente: cliente,
        );

        return AuthResult(user: resolvedUser, token: token, cliente: cliente);
      }

      if (response.statusCode == 422) {
        throw ValidationException(
          _localizedMessage(
            payload['message'],
            'No se pudo completar el registro',
          ),
        );
      }

      if (response.statusCode >= 500) {
        throw const ServerException();
      }

      throw ValidationException(
        _localizedMessage(payload['message'], 'Error al registrar usuario'),
      );
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } catch (error) {
      if (error is AppException) rethrow;
      throw UnknownException(error.toString());
    }
  }

  @override
  Future<void> actualizarPassword(
    String clienteId, {
    required String password,
    required String passwordConfirmation,
  }) async {
    final normalizedClienteId = clienteId.trim();
    if (normalizedClienteId.isEmpty) {
      throw const ValidationException('No se pudo identificar al cliente.');
    }
    if (password.trim().length < 8) {
      throw const ValidationException(
        'La contraseña debe tener al menos 8 caracteres.',
      );
    }
    if (password != passwordConfirmation) {
      throw const ValidationException('Las contraseñas no coinciden.');
    }

    try {
      final response = await client.patch(
        Uri.parse(
          ApiConfig.endpoint(
            baseUrl,
            ApiConfig.clientesPasswordPath,
            clienteId: normalizedClienteId,
          ),
        ),
        headers: await _headers(
          integrationToken: ApiConfig.clientesPasswordToken,
        ),
        body: jsonEncode({
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      );

      final payload = response.body.trim().isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 || response.statusCode == 204) {
        return;
      }

      final message = payload['message']?.toString();
      switch (response.statusCode) {
        case 401:
          throw const UnauthorizedException(
            'La sesión o token de integración no es válido.',
          );
        case 403:
          throw const ForbiddenException(
            'No tienes permiso para cambiar la contraseña.',
          );
        case 404:
          throw const NotFoundException(
            'No se encontró el cliente solicitado.',
          );
        case 422:
          throw ValidationException(
            message ?? 'Los datos de la contraseña no son válidos.',
          );
        default:
          if (response.statusCode >= 500) {
            throw const ServerException();
          }
          throw ValidationException(
            message ?? 'No se pudo actualizar la contraseña.',
          );
      }
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } on FormatException {
      throw const ServerException('La respuesta del servidor no es válida.');
    } catch (error) {
      if (error is AppException) rethrow;
      throw UnknownException(error.toString());
    }
  }

  @override
  Future<void> logout() async {
    await sessionService.clearSession();
  }

  @override
  Future<bool> verificarSesionActiva() async {
    final session = await sessionService.readSession();
    return session != null && session.token.isNotEmpty;
  }
}
