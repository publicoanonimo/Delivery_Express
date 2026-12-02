import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/cliente_model.dart';
import '../models/resumen_solicitudes_model.dart';
import '../models/solicitud_model.dart';
import '../models/solicitudes_paginadas.dart';
import '../services/api_http_client.dart';
import 'cliente_repository.dart';

class ClienteRepositoryApi implements ClienteRepository {
  final String baseUrl;
  final http.Client client;

  ClienteRepositoryApi({required this.baseUrl, http.Client? client})
    : client =
          client ??
          createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  @override
  Future<ClienteModel> obtenerDatosCliente(String clienteId) async {
    try {
      final response = await client
          .get(
            Uri.parse(
              ApiConfig.endpoint(
                baseUrl,
                ApiConfig.clientesPerfilPath,
                clienteId: clienteId,
              ),
            ),
            headers: _headers(ApiConfig.clientesPerfilToken),
          )
          .timeout(const Duration(seconds: 20));

      final payload = _decodePayload(response);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ValidationException(
          'El token de cliente no tiene permiso o fue dado de baja.',
        );
      }
      if (response.statusCode == 404) {
        throw const NotFoundException('Cliente no encontrado.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          payload['message']?.toString() ??
              'Error al obtener datos del cliente: ${response.statusCode}',
        );
      }

      final rawCliente = payload['cliente'] is Map<String, dynamic>
          ? payload['cliente'] as Map<String, dynamic>
          : payload['data'] is Map<String, dynamic>
          ? payload['data']['cliente'] as Map<String, dynamic>? ??
                payload['data']
          : null;

      if (rawCliente == null) {
        throw const ServerException(
          'La API no devolvió el perfil del cliente.',
        );
      }

      return ClienteModel.fromJson(rawCliente);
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
  Future<List<SolicitudModel>> obtenerHistorial(String clienteId) async {
    try {
      final response = await client
          .get(
            Uri.parse(
              ApiConfig.endpoint(
                baseUrl,
                ApiConfig.solicitudesClientePath,
                clienteId: clienteId,
              ),
            ).replace(queryParameters: {'per_page': '50', 'page': '1'}),
            headers: _headers(ApiConfig.solicitudesClienteToken),
          )
          .timeout(const Duration(seconds: 20));

      final payload = _decodePayload(response);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ValidationException(
          'El token de solicitudes no tiene permiso o fue dado de baja.',
        );
      }
      if (response.statusCode == 404) {
        throw const NotFoundException('Cliente no encontrado.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          payload['message']?.toString() ??
              'Error al obtener historial: ${response.statusCode}',
        );
      }

      final paginated = SolicitudesPaginadas.fromJson(payload);
      return paginated.solicitudes;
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
  Future<ResumenSolicitudesModel> obtenerResumen(String clienteId) async {
    try {
      final response = await client
          .get(
            Uri.parse(
              ApiConfig.endpoint(
                baseUrl,
                ApiConfig.clientesResumenPath,
                clienteId: clienteId,
              ),
            ),
            headers: _headers(ApiConfig.clientesResumenToken),
          )
          .timeout(const Duration(seconds: 20));

      final payload = _decodePayload(response);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ValidationException(
          'El token de resumen no tiene permiso o fue dado de baja.',
        );
      }
      if (response.statusCode == 404) {
        throw const NotFoundException('Cliente no encontrado.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          payload['message']?.toString() ??
              'Error al obtener resumen: ${response.statusCode}',
        );
      }

      return ResumenSolicitudesModel.fromJson(payload);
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
  Future<SolicitudModel> crearSolicitud(SolicitudModel solicitud) async {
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
            body: jsonEncode(solicitud.toJson()),
          )
          .timeout(const Duration(seconds: 20));

      final payload = _decodePayload(response);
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

      final rawSolicitud = payload['solicitud'] is Map<String, dynamic>
          ? payload['solicitud'] as Map<String, dynamic>
          : payload['data'] is Map<String, dynamic>
          ? payload['data'] as Map<String, dynamic>
          : payload;

      return SolicitudModel.fromJson(rawSolicitud);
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

  Map<String, dynamic> _decodePayload(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ServerException('La respuesta de la API no es válida.');
    }
    return decoded;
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

  @override
  Future<ClienteModel> actualizarPerfilCliente(
    String clienteId, {
    required String name,
    required String numeroCarnet,
    required String telefono,
    required String direccion,
  }) async {
    try {
      final url = ApiConfig.endpoint(
        baseUrl,
        ApiConfig.clientesEditarPath,
        clienteId: clienteId,
      );
      final integrationToken = ApiConfig.clientesEditarToken;
      final requestBody = {
        'name': name,
        'numero_carnet': numeroCarnet,
        'telefono': telefono,
        'direccion': direccion,
      };

      final response = await client.patch(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $integrationToken',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      final payload = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final rawCliente = payload is Map<String, dynamic>
            ? payload['cliente']
            : null;
        if (rawCliente is! Map<String, dynamic>) {
          throw const ServerException(
            'El servidor no devolvió los datos actualizados del cliente.',
          );
        }
        return ClienteModel.fromJson(rawCliente);
      }

      final message = payload is Map<String, dynamic>
          ? payload['message']?.toString()
          : null;
      switch (response.statusCode) {
        case 401:
          throw const UnauthorizedException(
            'El token de integración no es válido o está vencido.',
          );
        case 403:
          throw const ForbiddenException(
            'El token no tiene permiso para editar clientes.',
          );
        case 404:
          throw const NotFoundException('No se encontró el cliente.');
        case 422:
          throw ValidationException(
            message ?? 'Los datos del perfil no son válidos.',
          );
        default:
          if (response.statusCode >= 500) throw const ServerException();
          throw UnknownException(message ?? 'No se pudo actualizar el perfil.');
      }
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } on FormatException {
      throw const ServerException('La respuesta del servidor no es válida.');
    } catch (error) {
      throw UnknownException(error.toString());
    }
  }
}
