import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyco/models/registro_request.dart';
import 'package:proyco/models/solicitud_crear_request.dart';
import 'package:proyco/repositories/admin_solicitudes_repository_api.dart';
import 'package:proyco/repositories/auth_repository_api.dart';
import 'package:proyco/repositories/cliente_repository_api.dart';
import 'package:proyco/repositories/correo_repository_api.dart';
import 'package:proyco/repositories/solicitud_repository_api.dart';
import 'package:proyco/services/session_service.dart';
import 'package:proyco/models/cliente_model.dart';

class _Session extends SessionService {
  @override
  Future<void> saveSession({
    required String clienteId,
    String? token,
    required String nombreCliente,
    String correoCliente = '',
    ClienteModel? cliente,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const base = 'https://example.test';
  setUp(() {
    dotenv.testLoad(
      fileInput: '''
API_CLIENTES_REGISTRO_PATH=/registro
API_CLIENTES_REGISTRO_TOKEN=registro-token
API_CLIENTES_EDITAR_PATH=/editar/{cliente}
API_CLIENTES_EDITAR_TOKEN=editar-token
API_CLIENTES_PASSWORD_PATH=/password/{cliente}
API_CLIENTES_PASSWORD_TOKEN=password-token
API_CLIENTES_PERFIL_PATH=/perfil/{cliente}
API_CLIENTES_PERFIL_TOKEN=perfil-token
API_SOLICITUDES_CREAR_PATH=/crear
API_SOLICITUDES_CREAR_TOKEN=crear-token
API_SOLICITUDES_ADMIN_PATH=/admin
API_SOLICITUDES_ADMIN_TOKEN=admin-token
API_CORREOS_ENVIAR_PATH=/correos
API_CORREOS_ENVIAR_TOKEN=correos-token
''',
    );
  });

  test(
    'Registro y cambio de password usan su ruta y credencial propias',
    () async {
      final calls = <String>[];
      final repository = AuthRepositoryApi(
        baseUrl: base,
        sessionService: _Session(),
        client: MockClient((request) async {
          calls.add(request.url.path);
          if (request.url.path == '/registro') {
            expect(request.method, 'POST');
            expect(request.headers['Authorization'], 'Bearer registro-token');
            return http.Response(
              jsonEncode({
                'token': 'session',
                'cliente': {'id': 701, 'name': 'prueba'},
              }),
              201,
            );
          }
          expect(request.url.toString(), '$base/password/701');
          expect(request.method, 'PATCH');
          expect(request.headers['Authorization'], 'Bearer password-token');
          return http.Response('', 204);
        }),
      );
      final result = await repository.registrar(
        const RegistroRequest(
          name: 'prueba',
          email: 'prueba@example.test',
          password: 'test-password',
          passwordConfirmation: 'test-password',
          numeroCarnet: '1234567',
          telefono: '70000000',
          direccion: 'Direccion de prueba',
        ),
      );
      expect(result.user.id, 701);
      await repository.actualizarPassword(
        '701',
        password: 'test-password',
        passwordConfirmation: 'test-password',
      );
      expect(calls, ['/registro', '/password/701']);
    },
  );

  test('Perfil y edicion no comparten accidentalmente la credencial', () async {
    final repository = ClienteRepositoryApi(
      baseUrl: base,
      client: MockClient((request) async {
        final edit = request.method == 'PATCH';
        expect(request.url.path, edit ? '/editar/701' : '/perfil/701');
        expect(
          request.headers['Authorization'],
          edit ? 'Bearer editar-token' : 'Bearer perfil-token',
        );
        return http.Response('{"cliente":{"id":701,"name":"prueba"}}', 200);
      }),
    );
    expect(
      (await repository.obtenerDatosCliente('701')).nombreCompleto,
      'prueba',
    );
    await repository.actualizarPerfilCliente(
      '701',
      name: 'prueba',
      numeroCarnet: '1234567',
      telefono: '70000000',
      direccion: 'Direccion',
    );
  });

  for (final pagoEnDestino in [false, true]) {
    test(
      'Crear solicitud envía la tarifa correcta (destino: $pagoEnDestino)',
      () async {
        final repository = SolicitudRepositoryApi(
          baseUrl: base,
          client: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.toString(), '$base/crear');
            expect(request.headers['Authorization'], 'Bearer crear-token');
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['cliente_id'], 701);
            expect(body['precio'], pagoEnDestino ? 22.50 : 20.00);
            expect(body.containsKey('precio_base'), isFalse);
            if (pagoEnDestino) {
              expect(body['pago_destinatario'], isTrue);
              expect(body['recargo_pago_destino'], 2.50);
              expect(body['precio_sobrecargo'], 22.50);
            } else {
              expect(body.containsKey('pago_destinatario'), isFalse);
              expect(body.containsKey('recargo_pago_destino'), isFalse);
              expect(body.containsKey('precio_sobrecargo'), isFalse);
            }
            return http.Response(
              '{"solicitud":{"codigo_solicitud":"TEST-701"}}',
              201,
            );
          }),
        );
        expect(
          await repository.crearSolicitud(
            SolicitudCrearRequest(
              clienteId: 701,
              pagoDestinatario: pagoEnDestino,
              precioBase: 20,
              origen: 'La Paz',
              destinoId: 1,
              peso: 1,
              cantidad: 1,
              contenido: 'Documentos',
              nombreRemitente: 'prueba',
              carnet: '1234567',
              telefonoRemitente: '70000000',
              nombreDestinatario: 'Destino',
              telefonoDestinatario: '71111111',
              direccionRecojo: 'Origen',
              direccionEntrega: 'Destino',
            ),
          ),
          'TEST-701',
        );
      },
    );
  }

  test('Administracion conserva token exclusivo y parametros', () async {
    final repository = AdminSolicitudesRepositoryApi(
      baseUrl: base,
      client: MockClient((request) async {
        expect(request.url.path, '/admin');
        expect(request.headers['Authorization'], 'Bearer admin-token');
        expect(request.url.queryParameters['estado'], 'TRANSITO');
        return http.Response('{"data":[],"current_page":1,"last_page":1}', 200);
      }),
    );
    expect(
      (await repository.obtenerSolicitudes(estado: 'TRANSITO')).solicitudes,
      isEmpty,
    );
  });

  test(
    'Correo usa exclusivamente el token y ruta de envio de correos',
    () async {
      final repository = CorreoRepositoryApi(
        baseUrl: base,
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.toString(), '$base/correos');
          expect(request.headers['Authorization'], 'Bearer correos-token');
          expect(jsonDecode(request.body)['para'], ['prueba@example.test']);
          return http.Response('{}', 200);
        }),
      );
      await repository.enviarCorreo(
        para: ['prueba@example.test'],
        asunto: 'Prueba',
        mensaje: 'Mensaje',
      );
    },
  );
}
