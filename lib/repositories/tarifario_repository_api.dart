import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/tarifa_delivery_express.dart';
import '../services/api_http_client.dart';
import 'tarifario_repository.dart';

class TarifarioRepositoryApi implements TarifarioRepository {
  final http.Client client;
  final String endpoint;
  final String token;

  TarifarioRepositoryApi({
    required this.endpoint,
    required this.token,
    required this.client,
  });

  @override
  Future<List<TarifaDeliveryExpress>> obtenerTarifas({
    required int origenId,
    required int destinoId,
  }) async {
    if (token.trim().isEmpty) {
      throw const ValidationException(
        'Falta configurar la credencial del tarifario Delivery Express.',
      );
    }
    try {
      final uri = Uri.parse(endpoint);
      final response = await client
          .get(
            uri.replace(
              queryParameters: {
                ...uri.queryParameters,
                'origen_id': '$origenId',
                'destino_id': '$destinoId',
              },
            ),
            headers: {
              'Authorization': 'Bearer ${token.trim()}',
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 401) {
        throw const UnauthorizedException(
          'La credencial del tarifario no es válida o expiró.',
        );
      }
      if (response.statusCode == 403) {
        throw const ForbiddenException(
          'La credencial necesita el permiso tarifario:delivery-express:read.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          'No se pudo consultar el tarifario (${response.statusCode}).',
        );
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map<String, dynamic> || body['data'] is! List) {
        throw const FormatException('Se esperaba data como lista');
      }
      return (body['data'] as List).map((row) {
        if (row is! Map<String, dynamic>) {
          throw const FormatException('Registro de tarifa inválido');
        }
        return TarifaDeliveryExpress.fromJson(row);
      }).toList();
    } on async.TimeoutException {
      throw const TimeoutException();
    } on http.ClientException {
      throw const ConnectionException();
    } on FormatException {
      throw const ServerException(
        'La API devolvió un formato de tarifario inválido.',
      );
    }
  }
}

http.Client crearClienteTarifario() =>
    createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);
