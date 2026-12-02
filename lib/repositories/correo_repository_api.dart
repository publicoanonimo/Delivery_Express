import 'dart:async' as async;
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../services/api_http_client.dart';
import 'correo_repository.dart';

class CorreoRepositoryApi implements CorreoRepository {
  final String baseUrl;
  final http.Client client;

  CorreoRepositoryApi({required this.baseUrl, http.Client? client})
    : client =
          client ??
          createApiClient(allowBadCertificate: ApiConfig.allowBadCertificate);

  @override
  Future<void> enviarCorreo({
    required List<String> para,
    required String asunto,
    required String mensaje,
  }) async {
    try {
      final response = await client
          .post(
            Uri.parse(ApiConfig.endpoint(baseUrl, ApiConfig.correosEnviarPath)),
            headers: {
              'Authorization': 'Bearer ${ApiConfig.correosEnviarToken}',
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'para': para,
              'cc': <String>[],
              'cco': <String>[],
              'asunto': asunto,
              'mensaje': mensaje,
              'formato': 'html',
              'responder_a': 'noreply@correos.gob.bo',
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 502) {
        throw const ServicioCorreoNoDisponibleException();
      }
      if (response.statusCode == 401) {
        throw const UnauthorizedException(
          'La autorización del servicio de correo no es válida.',
        );
      }
      if (response.statusCode == 403) {
        throw const ForbiddenException(
          'No tienes permiso para enviar correos de verificación.',
        );
      }
      if (response.statusCode == 422) {
        throw ValidationException(_messageFrom(response.body));
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ServerException(
          'No se pudo enviar el correo: ${response.statusCode}',
        );
      }
    } on async.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } on http.ClientException {
      throw const ConnectionException();
    } catch (error) {
      throw UnknownException(error.toString());
    }
  }

  String _messageFrom(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } on FormatException {
      // La respuesta no contiene JSON legible.
    }
    return 'Los datos del correo de verificación no son válidos.';
  }
}
