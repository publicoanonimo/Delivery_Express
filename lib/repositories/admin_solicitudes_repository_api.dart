import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/solicitudes_admin_paginadas.dart';
import '../services/api_http_client.dart';
import 'admin_solicitudes_repository.dart';

class AdminSolicitudesRepositoryApi implements AdminSolicitudesRepository {
  final String baseUrl;
  final String? authorizationToken;
  final http.Client client;

  AdminSolicitudesRepositoryApi({
    required this.baseUrl,
    this.authorizationToken,
    http.Client? client,
  }) : client =
           client ??
           createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);

  @override
  Future<SolicitudesAdminPaginadas> obtenerSolicitudes({
    int page = 1,
    int perPage = 20,
    String? estado,
  }) async {
    final query = <String, String>{'page': '$page', 'per_page': '$perPage'};
    if (estado != null && estado.trim().isNotEmpty) {
      query['estado'] = estado.trim();
    }

    final uri = Uri.parse(
      ApiConfig.endpoint(baseUrl, ApiConfig.solicitudesAdminPath),
    ).replace(queryParameters: query);

    try {
      final response = await client
          .get(
            uri,
            headers: {
              'Authorization':
                  'Bearer ${authorizationToken?.isNotEmpty == true ? authorizationToken : ApiConfig.solicitudesAdminToken}',
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const ValidationException(
          'El token administrativo no tiene permiso o fue dado de baja.',
        );
      }
      if (response.statusCode == 404) {
        throw const NotFoundException(
          'El endpoint de solicitudes administrativas no fue encontrado.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          'Error al obtener solicitudes administrativas: ${response.statusCode}',
        );
      }
      return SolicitudesAdminPaginadas.fromJson(decoded);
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
}
