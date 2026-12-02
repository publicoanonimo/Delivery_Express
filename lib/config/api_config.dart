import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static const String _buildEnvironment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static bool get isProduction =>
      _buildEnvironment.trim().toLowerCase() == 'production';

  static String _env(String key, {String fallback = ''}) {
    try {
      return dotenv.env[key] ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  static final String _fallbackSalt = 'delivery-express-google-auth-salt';

  static String get baseUrl {
    final environmentKey = isProduction
        ? 'API_BASE_URL_PRODUCTION'
        : 'API_BASE_URL_DEVELOPMENT';
    final environmentUrl = _env(environmentKey).trim();
    if (environmentUrl.isNotEmpty) return _normalizeBaseUrl(environmentUrl);

    if (isProduction) {
      throw StateError(
        'API_BASE_URL_PRODUCTION must be configured for production builds.',
      );
    }

    final legacyDevelopmentUrl = _env('API_BASE_URL').trim();
    if (legacyDevelopmentUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL_DEVELOPMENT or API_BASE_URL must be configured.',
      );
    }
    return _normalizeBaseUrl(legacyDevelopmentUrl);
  }

  static String _normalizeBaseUrl(String value) =>
      value.replaceFirst(RegExp(r'/+$'), '');

  static String get googleAuthSalt =>
      _env('GOOGLE_AUTH_SALT', fallback: _fallbackSalt);

  // Los nombres anteriores se aceptan para instalaciones/configuraciones existentes.
  static String _setting(String key, {String? legacy, String fallback = ''}) {
    final value = _env(key).trim();
    if (value.isNotEmpty) return value;
    final previous = legacy == null ? '' : _env(legacy).trim();
    return previous.isNotEmpty ? previous : fallback;
  }

  static String endpoint(String base, String path, {String? clienteId}) {
    final resolved = path.replaceAll(
      '{cliente}',
      Uri.encodeComponent(clienteId ?? ''),
    );
    final uri = Uri.tryParse(resolved);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      return resolved;
    }
    return '${_normalizeBaseUrl(base)}/${resolved.replaceFirst(RegExp(r'^/+'), '')}';
  }

  static String get googleServerClientId => _env('GOOGLE_SERVER_CLIENT_ID');
  static String get googleTokenInfoUrl => _setting(
    'API_GOOGLE_TOKENINFO_URL',
    fallback: 'https://oauth2.googleapis.com/tokeninfo',
  );

  static String get clientesLoginPath => _setting(
    'API_CLIENTES_LOGIN_PATH',
    legacy: 'API_CLIENT_LOGIN_PATH',
    fallback: '/api/integraciones/clientes/login',
  );
  static String get clientesLoginToken =>
      _setting('API_CLIENTES_LOGIN_TOKEN', legacy: 'TOKEN_INTEGRACION_LOGIN');

  static String get clientesRegistroPath => _setting(
    'API_CLIENTES_REGISTRO_PATH',
    fallback: '/api/integraciones/clientes',
  );
  static String get clientesRegistroToken => _setting(
    'API_CLIENTES_REGISTRO_TOKEN',
    legacy: 'TOKEN_INTEGRACION_CREAR_USUARIO',
  );

  static String get clientesPerfilPath => _setting(
    'API_CLIENTES_PERFIL_PATH',
    fallback: '/api/integraciones/clientes/{cliente}',
  );
  static String get clientesPerfilToken => _setting(
    'API_CLIENTES_PERFIL_TOKEN',
    legacy: 'TOKEN_INTEGRACION_OBTENER_PAQUETES',
  );

  static String get clientesResumenPath => _setting(
    'API_CLIENTES_RESUMEN_PATH',
    fallback: '/api/integraciones/clientes/{cliente}/resumen',
  );
  static String get clientesResumenToken => _setting(
    'API_CLIENTES_RESUMEN_TOKEN',
    legacy: 'TOKEN_INTEGRACION_OBTENER_PAQUETES',
  );

  static String get clientesEditarPath => _setting(
    'API_CLIENTES_EDITAR_PATH',
    fallback: '/api/integraciones/clientes/{cliente}',
  );
  static String get clientesEditarToken => _setting(
    'API_CLIENTES_EDITAR_TOKEN',
    legacy: 'TOKEN_INTEGRACION_EDITAR_CLIENTE',
  );

  static String get clientesPasswordPath => _setting(
    'API_CLIENTES_PASSWORD_PATH',
    fallback: '/api/integraciones/clientes/{cliente}/password',
  );
  static String get clientesPasswordToken => _setting(
    'API_CLIENTES_PASSWORD_TOKEN',
    legacy: 'TOKEN_INTEGRACION_CAMBIAR_PASSWORD',
  );

  static String get solicitudesClientePath => _setting(
    'API_SOLICITUDES_CLIENTE_PATH',
    fallback: '/api/integraciones/clientes/{cliente}/solicitudes',
  );
  // Seleccion explicita: no cambiar de credencial tras un rechazo del servidor.
  static String get solicitudesClienteAuthMode => _setting(
    'API_SOLICITUDES_CLIENTE_AUTH',
    fallback: 'session',
  ).toLowerCase();

  static String get solicitudesClienteToken => _setting(
    'API_SOLICITUDES_CLIENTE_TOKEN',
    legacy: 'TOKEN_INTEGRACION_OBTENER_PAQUETES',
  );

  static String get solicitudesCrearPath => _setting(
    'API_SOLICITUDES_CREAR_PATH',
    fallback: '/api/integraciones/solicitudes-clientes',
  );
  static String get solicitudesCrearToken => _setting(
    'API_SOLICITUDES_CREAR_TOKEN',
    legacy: 'TOKEN_INTEGRACION_CREAR_SOLICITUD',
  );

  static String get solicitudesAdminPath => _setting(
    'API_SOLICITUDES_ADMIN_PATH',
    legacy: 'API_ADMIN_SOLICITUDES_PATH',
    fallback: '/api/integraciones/solicitudes-clientes',
  );
  static String get solicitudesAdminToken => _setting(
    'API_SOLICITUDES_ADMIN_TOKEN',
    legacy: 'TOKEN_ADMIN_SOLICITUDES',
  );

  static String get paquetesEventosPath =>
      _setting('API_PAQUETES_EVENTOS_PATH', fallback: '/api/paquetes-eventos');
  static String get paquetesEventosToken => _setting(
    'API_PAQUETES_EVENTOS_TOKEN',
    legacy: 'TOKEN_INTEGRACION_PAQUETES_EVENTOS',
  );

  static String get correosEnviarPath => _setting(
    'API_CORREOS_ENVIAR_PATH',
    fallback: '/api/integraciones/correos/enviar',
  );
  static String get correosEnviarToken =>
      _setting('API_CORREOS_ENVIAR_TOKEN', legacy: 'TOKEN_INTEGRACION_CORREOS');

  static String get paquetesEventosUrl {
    final configured = _env('API_PAQUETES_EVENTOS_URL').trim();
    if (configured.isNotEmpty) return configured;
    final path = paquetesEventosPath;
    final uri = Uri.tryParse(path);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      return path;
    }
    return endpoint(baseUrl, path);
  }

  static String get tarifarioDeliveryExpressUrl {
    final path = _setting(
      'API_TARIFARIO_DELIVERY_EXPRESS_PATH',
      fallback: '/api/tarifarios/delivery-express',
    );
    final uri = Uri.parse(path);
    return uri.hasScheme ? path : endpoint(baseUrl, path);
  }

  static String get tarifarioDeliveryExpressToken =>
      _setting('API_TARIFARIO_DELIVERY_EXPRESS_TOKEN');

  static bool get allowBadCertificate {
    final explicitFlag = _env(
      'API_ALLOW_BAD_CERTIFICATE',
      fallback: 'false',
    ).toLowerCase();
    return explicitFlag == 'true' && kDebugMode;
  }
}
