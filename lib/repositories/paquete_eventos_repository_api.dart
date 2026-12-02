import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/paquete_evento_model.dart';
import '../services/api_http_client.dart';
import 'paquete_eventos_repository.dart';

class PaqueteEventosRepositoryApi implements PaqueteEventosRepository {
  final String baseUrl;
  final http.Client client;
  final String? endpoint;

  PaqueteEventosRepositoryApi({
    required this.baseUrl,
    this.endpoint,
    http.Client? client,
  }) : client =
           client ??
           createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);

  @override
  Future<List<PaqueteEventoModel>> obtenerEventos() async {
    final token = ApiConfig.paquetesEventosToken.trim();
    if (token.isEmpty) {
      throw const ValidationException(
        'Configura API_PAQUETES_EVENTOS_TOKEN en el archivo .env.',
      );
    }

    try {
      final endpointUri = Uri.parse(
        endpoint ?? ApiConfig.endpoint(baseUrl, ApiConfig.paquetesEventosPath),
      );
      final uri = endpointUri.replace(
        queryParameters: {
          ...endpointUri.queryParameters,
          'per_page': '50',
          'page': '1',
        },
      );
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
        throw const ValidationException(
          'El token de eventos no tiene permiso o fue dado de baja.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          'Error al obtener eventos de paquetes: ${response.statusCode}',
        );
      }
      return parsePaqueteEventos(jsonDecode(response.body));
    } on async.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } on FormatException {
      throw const ServerException(
        'La API de eventos devolvió un JSON inválido.',
      );
    } catch (error) {
      throw UnknownException(error.toString());
    }
  }
}
