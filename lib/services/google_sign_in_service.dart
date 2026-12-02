import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';

class GoogleIdentity {
  final String idToken;
  final String email;
  final String? sub;

  const GoogleIdentity({required this.idToken, required this.email, this.sub});
}

class GoogleSignInService {
  static String generarPasswordDesdeGoogleSub(String googleSub) {
    final bytes = utf8.encode('${ApiConfig.googleAuthSalt}_$googleSub');
    final hash = sha256.convert(bytes).bytes;
    const letters = 'abcdefghijklmnopqrstuvwxyz';
    const alphanumeric =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final password = StringBuffer()
      ..writeCharCode(65 + hash[0] % 26)
      ..write(letters[hash[1] % letters.length])
      ..writeCharCode(48 + hash[2] % 10);

    for (var index = 3; index < 10; index++) {
      password.write(alphanumeric[hash[index] % alphanumeric.length]);
    }

    return password.toString();
  }

  static String generarPasswordLegadaDesdeGoogleSub(String googleSub) {
    final bytes = utf8.encode('${ApiConfig.googleAuthSalt}_$googleSub');
    final hash = sha256.convert(bytes).toString();
    final base = hash.substring(0, 20);
    return '${base[0].toUpperCase()}${base.substring(1)}1';
  }

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
    clientId: kIsWeb ? ApiConfig.googleServerClientId : null,
    serverClientId: kIsWeb ? null : ApiConfig.googleServerClientId,
  );

  Future<GoogleIdentity?> obtenerCuentaDeGoogle() async {
    try {
      if (kDebugMode) {
        debugPrint('[Google][FLOW] iniciando autenticación');
      }
      if (ApiConfig.googleServerClientId.trim().isEmpty) {
        throw const ValidationException(
          'Falta configurar GOOGLE_SERVER_CLIENT_ID.',
        );
      }

      try {
        await _googleSignIn.signOut();
      } catch (_) {
        if (kDebugMode) {
          debugPrint('[Google][FLOW] limpieza previa no disponible');
        }
      }

      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return null;
      }

      final email = googleUser.email;
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const UnknownException(
          'Google no devolvió un token de identificación.',
        );
      }

      final googleSub = _extraerSubDesdeToken(idToken);
      await _verificarTokenConGoogle(idToken);
      return GoogleIdentity(idToken: idToken, email: email, sub: googleSub);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[Google][FLOW] autenticación fallida: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      throw const UnknownException(
        'No se pudo verificar tu cuenta de Google, intenta de nuevo.',
      );
    }
  }

  String? _extraerSubDesdeToken(String idToken) {
    try {
      final segments = idToken.split('.');
      if (segments.length < 2) return null;
      final payload = segments[1];
      final normalized = payload.replaceAll('-', '+').replaceAll('_', '/');
      final padding = normalized.length % 4;
      final padded = padding == 0
          ? normalized
          : normalized + '=' * (4 - padding);
      final decoded = base64Url.decode(padded);
      final claims = jsonDecode(utf8.decode(decoded)) as Map<String, dynamic>;
      return claims['sub']?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> _verificarTokenConGoogle(String idToken) async {
    try {
      final response = await http
          .get(
            Uri.parse(
              ApiConfig.googleTokenInfoUrl,
            ).replace(queryParameters: {'id_token': idToken}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        if (kDebugMode) {
          debugPrint('[Google][FLOW] token no aceptado por Google');
        }
        return;
      }

      if (kDebugMode) {
        debugPrint('[Google][FLOW] token validado por Google');
      }
    } catch (_) {
      if (kDebugMode) {
        debugPrint('[Google][FLOW] verificación de token fallida');
      }
    }
  }
}
