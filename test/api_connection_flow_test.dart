import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyco/config/api_config.dart';
import 'package:proyco/exceptions/app_exception.dart';
import 'package:proyco/models/cliente_model.dart';
import 'package:proyco/models/solicitud_model.dart';
import 'package:proyco/models/user_model.dart';
import 'package:proyco/providers/auth_provider.dart';
import 'package:proyco/providers/cliente_panel_provider.dart';
import 'package:proyco/providers/historial_provider.dart';
import 'package:proyco/providers/notification_provider.dart';
import 'package:proyco/providers/solicitud_repository_provider.dart';
import 'package:proyco/providers/view_state.dart';
import 'package:proyco/repositories/auth_repository_api.dart';
import 'package:proyco/repositories/solicitud_repository_api.dart';
import 'package:proyco/services/notification_service.dart';
import 'package:proyco/services/session_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _base = 'https://api.example.test';

Map<String, dynamic> _emptyHistory() => {
  'cliente': {
    'id': 701,
    'codigo_cliente': 'COD000678',
    'name': 'prueba',
    'email': 'prueba10@gmail.com',
  },
  'solicitudes': {
    'current_page': 1,
    'data': [],
    'last_page': 1,
    'next_page_url': null,
    'per_page': 15,
    'total': 0,
  },
};

class _MemorySession extends SessionService {
  String? savedId;
  @override
  Future<void> saveSession({
    required String clienteId,
    String? token,
    required String nombreCliente,
    String correoCliente = '',
    ClienteModel? cliente,
  }) async {
    savedId = clienteId;
  }
}

class _ClientAuth extends AuthNotifier {
  _ClientAuth(super.ref);
  @override
  Future<void> restoreSession() async {
    state = const AuthState(
      isInitialized: true,
      user: AuthUser(id: 701, name: 'prueba', email: 'prueba10@gmail.com'),
      token: 'session-token',
    );
  }
}

class _FailingNotifications extends NotificationService {
  @override
  Future<void> verificarCambios(
    String clienteId,
    List<SolicitudModel> solicitudes, {
    bool requestPermission = true,
  }) async {
    throw StateError('Notificaciones no disponibles');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.testLoad(
      fileInput:
          '''
API_BASE_URL_DEVELOPMENT=$_base
API_CLIENTES_LOGIN_PATH=/custom/login
API_CLIENTES_LOGIN_TOKEN=login-integration
API_SOLICITUDES_CLIENTE_PATH=/custom/clientes/{cliente}/solicitudes
API_SOLICITUDES_CLIENTE_TOKEN=history-integration
''',
    );
  });

  test(
    'Nuevas variables tienen prioridad y las anteriores siguen funcionando',
    () {
      dotenv.testLoad(
        fileInput: '''
TOKEN_INTEGRACION_LOGIN=old-login
API_CLIENTES_LOGIN_TOKEN=new-login
TOKEN_INTEGRACION_OBTENER_PAQUETES=old-history
''',
      );
      expect(ApiConfig.clientesLoginToken, 'new-login');
      expect(ApiConfig.solicitudesClienteToken, 'old-history');
      expect(ApiConfig.clientesPerfilToken, 'old-history');
      expect(ApiConfig.clientesResumenToken, 'old-history');
    },
  );

  test(
    'Resuelve rutas absolutas, relativas y el identificador del cliente',
    () {
      expect(
        ApiConfig.endpoint(
          '$_base/',
          'api/clientes/{cliente}',
          clienteId: '701',
        ),
        '$_base/api/clientes/701',
      );
      expect(
        ApiConfig.endpoint(
          _base,
          'https://other.test/clientes/{cliente}',
          clienteId: '701',
        ),
        'https://other.test/clientes/701',
      );
    },
  );

  for (final nested in [false, true]) {
    test(
      'Login prioriza cliente 701 sobre user 50 (anidado=$nested)',
      () async {
        final session = _MemorySession();
        final profile = {
          'user': {'id': 50, 'name': 'Cuenta', 'email': 'prueba10@gmail.com'},
          'cliente': _emptyHistory()['cliente'],
        };
        final repository = AuthRepositoryApi(
          baseUrl: _base,
          sessionService: session,
          client: MockClient((request) async {
            expect(request.url.toString(), '$_base/custom/login');
            expect(
              request.headers['Authorization'],
              'Bearer login-integration',
            );
            expect(jsonDecode(request.body)['email'], 'prueba10@gmail.com');
            return http.Response(
              jsonEncode({
                'access_token': 'session-token',
                if (nested) 'data': profile else ...profile,
              }),
              200,
            );
          }),
        );
        final result = await repository.login(
          'prueba10@gmail.com',
          'test-password',
        );
        expect(result.user.id, 701);
        expect(result.user.name, 'prueba');
        expect(result.token, 'session-token');
        expect(session.savedId, '701');
      },
    );
  }

  test(
    'Listado usa token de sesion y acepta cliente 701 sin solicitudes',
    () async {
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'session-token',
        client: MockClient((request) async {
          expect(request.url.path, '/custom/clientes/701/solicitudes');
          expect(request.headers['Authorization'], 'Bearer session-token');
          expect(request.url.queryParameters, {'page': '1', 'per_page': '50'});
          return http.Response(jsonEncode(_emptyHistory()), 200);
        }),
      );
      final page = await repository.obtenerSolicitudesCliente('701');
      expect(page.clienteId, 701);
      expect(page.solicitudes, isEmpty);
      expect(page.hasNextPage, isFalse);
    },
  );

  test('Modo integration usa la credencial configurada sin sesion', () async {
    dotenv.env['API_SOLICITUDES_CLIENTE_AUTH'] = 'integration';
    final repository = SolicitudRepositoryApi(
      baseUrl: _base,
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer history-integration');
        return http.Response(jsonEncode(_emptyHistory()), 200);
      }),
    );
    expect((await repository.obtenerSolicitudesCliente('701')).clienteId, 701);
  });

  test(
    'Integration no sustituye el token del env por una sesion guardada',
    () async {
      dotenv.env['API_SOLICITUDES_CLIENTE_AUTH'] = 'integration';
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'old-session-token',
        client: MockClient((request) async {
          expect(
            request.headers['Authorization'],
            'Bearer history-integration',
          );
          return http.Response(jsonEncode(_emptyHistory()), 200);
        }),
      );
      expect(
        (await repository.obtenerSolicitudesCliente('701')).clienteId,
        701,
      );
    },
  );

  test(
    'Integration sin token falla antes de llamar y no utiliza la sesion',
    () async {
      dotenv.env['API_SOLICITUDES_CLIENTE_AUTH'] = 'integration';
      dotenv.env.remove('API_SOLICITUDES_CLIENTE_TOKEN');
      var calls = 0;
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'session-token',
        client: MockClient((request) async {
          calls++;
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        repository.obtenerSolicitudesCliente('701'),
        throwsA(isA<ValidationException>()),
      );
      expect(calls, 0);
    },
  );

  test(
    '401 en integration identifica el token de API, no culpa a la sesion',
    () async {
      dotenv.env['API_SOLICITUDES_CLIENTE_AUTH'] = 'integration';
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'session-token',
        client: MockClient((request) async => http.Response('{}', 401)),
      );
      await expectLater(
        repository.obtenerSolicitudesCliente('701'),
        throwsA(
          isA<UnauthorizedException>().having(
            (error) => error.message,
            'mensaje',
            contains('API_SOLICITUDES_CLIENTE_TOKEN'),
          ),
        ),
      );
    },
  );

  test('Un modo incorrecto no envia ninguna credencial', () async {
    dotenv.env['API_SOLICITUDES_CLIENTE_AUTH'] = 'incorrecto';
    final repository = SolicitudRepositoryApi(
      baseUrl: _base,
      authorizationToken: 'session-token',
      client: MockClient((request) async => throw StateError('No debe llamar')),
    );
    await expectLater(
      repository.obtenerSolicitudesCliente('701'),
      throwsA(isA<ValidationException>()),
    );
  });

  test(
    '403 conserva error de permisos sin reintentar con otra credencial',
    () async {
      var calls = 0;
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'session-token',
        client: MockClient((request) async {
          calls++;
          return http.Response('{"message":"Sin permiso"}', 403);
        }),
      );
      await expectLater(
        repository.obtenerSolicitudesCliente('701'),
        throwsA(isA<ForbiddenException>()),
      );
      expect(calls, 1);
    },
  );

  test(
    'Panel muestra cliente y ceros aunque fallen notificaciones; historial vacio',
    () async {
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'session-token',
        client: MockClient(
          (request) async => http.Response(jsonEncode(_emptyHistory()), 200),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith((ref) => _ClientAuth(ref)),
          solicitudRepositoryProvider.overrideWithValue(repository),
          notificationServiceProvider.overrideWithValue(
            _FailingNotifications(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(clientePanelProvider.notifier).cargarDatos('701');
      final view = container.read(clientePanelProvider).viewState;
      expect(view, isA<ViewStateSuccess<ClientePanelData>>());
      final data = (view as ViewStateSuccess<ClientePanelData>).data;
      expect(data.cliente.nombreCompleto, 'prueba');
      expect(data.resumen.activas, 0);
      expect(data.historial, isEmpty);
      await container.read(historialProvider.notifier).loadHistorial('701');
      expect(
        container.read(historialProvider).viewState,
        isA<ViewStateEmpty<List<SolicitudModel>>>(),
      );
    },
  );
  test(
    'Panel cuenta entregados sin mezclarlos con recibidos ni activos',
    () async {
      final payload = _emptyHistory();
      final estados = [
        'ENTREGADO',
        ' entregada ',
        'RECIBIDO',
        'TRANSITO',
        'CARTERO',
        'SOLICITUD ENVIADA',
        'CANCELADO',
      ];
      payload['solicitudes']['data'] = [
        for (var i = 0; i < estados.length; i++)
          {
            'id': i + 1,
            'created_at': '2026-11-18T10:00:00',
            'updated_at': '2026-11-18T10:00:00',
            'estado_registro': {'nombre_estado': estados[i]},
          },
      ];
      final repository = SolicitudRepositoryApi(
        baseUrl: _base,
        authorizationToken: 'session-token',
        client: MockClient(
          (request) async => http.Response(jsonEncode(payload), 200),
        ),
      );
      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith(_ClientAuth.new),
          solicitudRepositoryProvider.overrideWithValue(repository),
          notificationServiceProvider.overrideWithValue(
            _FailingNotifications(),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(clientePanelProvider.notifier).cargarDatos('701');
      final view = container.read(clientePanelProvider).viewState;
      expect(view, isA<ViewStateSuccess<ClientePanelData>>());
      final resumen = (view as ViewStateSuccess<ClientePanelData>).data.resumen;
      expect(resumen.entregadas, 2);
      expect(resumen.enTransito, 2);
      expect(resumen.activas, 4);
      expect(resumen.canceladas, 1);
      expect(resumen.otros, 0);
    },
  );
}
