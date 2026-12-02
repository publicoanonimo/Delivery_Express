import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/solicitudes_paginadas.dart';
import '../models/solicitud_crear_request.dart';
import '../services/api_http_client.dart';
import 'solicitud_repository.dart';

class SolicitudRepositoryApi implements SolicitudRepository {
  final String baseUrl;
  final String? authorizationToken;
  final http.Client client;

  SolicitudRepositoryApi({
    required this.baseUrl,
    this.authorizationToken,
    http.Client? client,
  }) : client =
           client ??
           createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);

  String _tokenParaConsultarSolicitudes() {
    final mode = ApiConfig.solicitudesClienteAuthMode;
    if (mode != 'integration' && mode != 'session') {
      throw const ValidationException(
        'Configura API_SOLICITUDES_CLIENTE_AUTH como integration o session.',
      );
    }
    final token =
        (mode == 'integration'
                ? ApiConfig.solicitudesClienteToken
                : authorizationToken ?? '')
            .trim();
    if (token.isEmpty) {
      if (mode == 'integration') {
        throw const ValidationException(
          'Falta configurar API_SOLICITUDES_CLIENTE_TOKEN en .env.',
        );
      }
      throw const UnauthorizedException(
        'No hay un token de sesión. Inicia sesión nuevamente.',
      );
    }
    return token;
  }

  @override
  Future<SolicitudesPaginadas> obtenerSolicitudesCliente(
    String clienteId, {
    int page = 1,
    int perPage = 50,
  }) async {
    final token = _tokenParaConsultarSolicitudes();
    final integration = ApiConfig.solicitudesClienteAuthMode == 'integration';
    final path = ApiConfig.solicitudesClientePath.replaceFirst(
      '{cliente}',
      Uri.encodeComponent(clienteId),
    );
    final uri = Uri.parse(
      ApiConfig.endpoint(baseUrl, path),
    ).replace(queryParameters: {'per_page': '$perPage', 'page': '$page'});

    try {
      final response = await client
          .get(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 401 || response.statusCode == 403) {
        if (response.statusCode == 401) {
          throw UnauthorizedException(
            integration
                ? 'La API rechazó API_SOLICITUDES_CLIENTE_TOKEN (401). '
                      'Revisa el token configurado y reinicia la aplicación.'
                : 'La sesión no es válida o ha vencido. Inicia sesión nuevamente.',
          );
        }
        throw const ForbiddenException(
          'La API de solicitudes rechazó el acceso (403). Revisa los permisos '
          'del token de sesión o de API_SOLICITUDES_CLIENTE_TOKEN en el backend.',
        );
      }
      if (response.statusCode == 404) {
        throw const NotFoundException('Cliente no encontrado.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          'Error al obtener solicitudes: ${response.statusCode}',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ServerException(
          'La respuesta de solicitudes no es válida.',
        );
      }
      return SolicitudesPaginadas.fromJson(decoded);
    } on async.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } on FormatException {
      throw const ServerException('La API devolvió un JSON inválido.');
    } catch (error) {
      throw UnknownException(error.toString());
    }
  }

  @override
  Future<String> crearSolicitud(SolicitudCrearRequest request) async {
    try {
      final response = await client
          .post(
            Uri.parse(
              ApiConfig.endpoint(baseUrl, ApiConfig.solicitudesCrearPath),
            ),
            headers: {
              'Authorization': 'Bearer ${ApiConfig.solicitudesCrearToken}',
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(const Duration(seconds: 20));

      final decoded = jsonDecode(response.body);
      final payload = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ValidationException(
          'El token de creación no tiene permiso o fue dado de baja.',
        );
      }
      if (response.statusCode == 404) {
        throw const NotFoundException(
          'El endpoint de creación no fue encontrado.',
        );
      }
      if (response.statusCode == 422) {
        throw ValidationException(_validationMessage(payload));
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          payload['message']?.toString() ??
              'Error al crear solicitud: ${response.statusCode}',
        );
      }

      final solicitud = payload['solicitud'];
      final code = solicitud is Map
          ? solicitud['codigo_solicitud']?.toString().trim() ?? ''
          : '';
      if (code.isEmpty) {
        throw const ServerException(
          'La API no devolvió el código de la solicitud.',
        );
      }
      return code;
    } on async.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } on FormatException {
      throw const ServerException('La API devolvió un JSON inválido.');
    } catch (error) {
      throw UnknownException(error.toString());
    }
  }

  String _validationMessage(Map<String, dynamic> payload) {
    final errors = payload['errors'];
    if (errors is Map) {
      return errors.entries
          .map((entry) {
            final value = entry.value;
            final messages = value is List
                ? value.join(', ')
                : value.toString();
            return '${entry.key}: $messages';
          })
          .join('\n');
    }
    return payload['message']?.toString() ?? 'Datos de solicitud inválidos.';
  }
}
