import 'dart:async';
import 'dart:convert';

import 'package:proyco/providers/tarifario_provider.dart';
import 'package:proyco/models/tarifa_delivery_express.dart';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyco/models/solicitud_crear_request.dart';
import 'package:proyco/models/solicitudes_paginadas.dart';
import 'package:proyco/providers/crear_solicitud_provider.dart';
import 'package:proyco/providers/solicitud_repository_provider.dart';
import 'package:proyco/repositories/solicitud_repository.dart';
import 'package:proyco/repositories/solicitud_repository_api.dart';
import 'package:proyco/models/cliente_model.dart';
import 'package:proyco/models/user_model.dart';
import 'package:proyco/providers/auth_provider.dart';
import 'package:proyco/providers/crear_solicitud_draft_provider.dart';
import 'package:proyco/providers/location_provider.dart';
import 'package:proyco/screens/crear_solicitud_screen.dart';
import 'package:proyco/services/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Auth extends AuthNotifier {
  _Auth(super.ref);
  @override
  Future<void> restoreSession() async {
    state = const AuthState(
      isInitialized: true,
      user: AuthUser(
        id: 701,
        name: 'Cliente Prueba',
        email: 'cliente@example.test',
      ),
      cliente: ClienteModel(
        nombreCompleto: 'Cliente Prueba',
        correo: 'cliente@example.test',
        telefono: '70000000',
        ci: '1234567',
        ciudad: 'La Paz',
        direccion: 'Calle de prueba 123',
      ),
    );
  }
}

class _DisabledGps extends LocationService {
  int calls = 0;
  @override
  Future<Position?> obtenerUbicacionActual() async {
    calls++;
    throw const LocationServiceDisabledException('GPS desactivado');
  }
}

class _DelayedGps extends LocationService {
  final department = Completer<String?>();
  @override
  Future<Position?> obtenerUbicacionActual() async => Position(
    longitude: -68,
    latitude: -16,
    timestamp: DateTime(2026),
    accuracy: 1,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 1,
  );
  @override
  Future<String?> obtenerDepartamentoDesdeCoordenadas(double lat, double lng) =>
      department.future;
}

class _Solicitudes extends SolicitudRepositoryApi {
  final Completer<String> respuesta;
  final List<http.Request> peticiones;
  final solicitudes = <SolicitudCrearRequest>[];
  int consultas = 0;

  _Solicitudes() : this._(Completer<String>(), []);

  _Solicitudes._(this.respuesta, this.peticiones)
    : super(
        baseUrl: 'https://dev.example.test',
        client: MockClient((request) async {
          peticiones.add(request);
          final codigo = await respuesta.future;
          return http.Response(
            jsonEncode({
              'solicitud': {'codigo_solicitud': codigo},
            }),
            201,
          );
        }),
      );

  @override
  Future<String> crearSolicitud(SolicitudCrearRequest request) {
    solicitudes.add(request);
    return super.crearSolicitud(request);
  }

  @override
  Future<SolicitudesPaginadas> obtenerSolicitudesCliente(
    String clienteId, {
    int page = 1,
    int perPage = 50,
  }) async {
    consultas++;
    return SolicitudesPaginadas.fromJson({
      'cliente': {'id': 701},
      'solicitudes': {'data': []},
    });
  }
}

const _draft = CrearSolicitudDraft(
  paisDestino: 'La Paz',
  destinoSeleccionado: 'La Paz',
  destino: 'Calle Destino 123',
  descripcion: 'Documentos de prueba para el envio',
  destinatario: 'Juan Perez',
  telefono: '71111111',
);

Future<void> _open(
  WidgetTester tester,
  LocationService gps, {
  CrearSolicitudDraft draft = _draft,
  bool tarifaDisponible = true,
  RutaTarifario? rutaEsperada,
  SolicitudRepository? repository,
}) async {
  tester.view.physicalSize = const Size(1000, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (repository != null)
          solicitudRepositoryProvider.overrideWithValue(repository),
        tarifasRutaProvider.overrideWith((ref, ruta) async {
          if (rutaEsperada != null) expect(ruta, rutaEsperada);
          return [
            if (tarifaDisponible)
              TarifaDeliveryExpress(
                origenId: ruta.origenId,
                destinoId: ruta.destinoId,
                servicioExtraId: 1,
                precioPeso1: 20,
              ),
          ];
        }),
        authProvider.overrideWith((ref) => _Auth(ref)),
        locationServiceProvider.overrideWithValue(gps),
        crearSolicitudDraftProvider.overrideWith(
          (ref) => CrearSolicitudDraftNotifier()..update((_) => draft),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: CrearSolicitudScreen())),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
}

Finder get _origin => find.byType(DropdownButtonFormField<String>).first;

Future<void> _chooseOrigin(WidgetTester tester, String value) async {
  await tester.ensureVisible(_origin);
  await tester.tap(_origin);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(value).last);
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Puede llegar a confirmacion con origen manual y GPS desactivado',
    (tester) async {
      await _open(tester, _DisabledGps());
      await _chooseOrigin(tester, 'Tarija');
      expect(tester.state<FormFieldState<String>>(_origin).value, 'Tarija');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CrearSolicitudScreen)),
      );
      expect(container.read(crearSolicitudDraftProvider).paisOrigen, 'Tarija');
      final submit = find.text('CREAR SOLICITUD');
      await tester.ensureVisible(submit);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(submit);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Verifica tu Solicitud'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Confirma una sola vez y limpia al recibir el código', (
    tester,
  ) async {
    dotenv.testLoad(
      fileInput: """
API_SOLICITUDES_CREAR_PATH=/api/integraciones/solicitudes-clientes
API_SOLICITUDES_CREAR_TOKEN=token-de-prueba
""",
    );
    addTearDown(dotenv.clean);
    final repository = _Solicitudes();
    await _open(
      tester,
      _DisabledGps(),
      draft: _draft.copyWith(paisOrigen: 'La Paz'),
      repository: repository,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CrearSolicitudScreen)),
    );
    expect(find.text('20'), findsOneWidget);
    final destino = find.widgetWithText(TextButton, 'Destino');
    final origen = find.widgetWithText(TextButton, 'Origen');
    await tester.ensureVisible(destino);
    await tester.tap(destino);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('22.50'), findsOneWidget);
    expect(
      container.read(crearSolicitudDraftProvider).pagoDestinatario,
      isTrue,
    );
    await tester.tap(origen);
    await tester.pump();
    expect(find.text('20'), findsOneWidget);
    expect(find.text('22.50'), findsNothing);
    await tester.tap(destino);
    await tester.pump(const Duration(milliseconds: 300));

    final submit = find.text('CREAR SOLICITUD');
    await tester.ensureVisible(submit);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('22.50 Bs.'), findsOneWidget);
    final verify = find.text('Verificar pago');
    await tester.ensureVisible(verify);
    final posicion = tester.getCenter(verify);
    await tester.tap(verify);
    await tester.tapAt(posicion);
    await tester.pump();
    expect(repository.solicitudes, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Confirmar solicitud'), findsNothing);
    expect(repository.solicitudes, hasLength(1));
    expect(
      container.read(crearSolicitudDraftProvider).descripcion,
      _draft.descripcion,
    );

    final request = repository.solicitudes.single;
    expect(request.precioBase, 20);
    expect(request.precioSobrecargo, 22.50);
    final post = repository.peticiones.single;
    expect(post.method, 'POST');
    expect(post.url.path, '/api/integraciones/solicitudes-clientes');
    final body = jsonDecode(post.body) as Map<String, dynamic>;
    expect(body['pago_destinatario'], isTrue);
    expect(body['precio_sobrecargo'], 22.50);
    expect(body['precio'], 22.50);
    expect(body['recargo_pago_destino'], 2.50);
    final notifier = container.read(crearSolicitudProvider.notifier);
    await notifier.crearSolicitud(request);
    repository.respuesta.complete('DE-001');
    await tester.pumpAndSettle();
    await notifier.crearSolicitud(request);
    expect(repository.solicitudes, hasLength(1));
    expect(repository.peticiones, hasLength(1));
    expect(repository.consultas, 2);
    expect(find.text('DE-001'), findsOneWidget);
    expect(tester.state<FormFieldState<String>>(_origin).value, isNull);
    expect(container.read(crearSolicitudDraftProvider).descripcion, isEmpty);
    expect(
      container.read(crearSolicitudDraftProvider).pagoDestinatario,
      isFalse,
    );
    expect(find.text(_draft.descripcion), findsNothing);
    expect(find.text(_draft.destinatario), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Sin tarifa de API no abre confirmación ni usa importes locales', (
    tester,
  ) async {
    await _open(
      tester,
      _DisabledGps(),
      draft: _draft.copyWith(paisOrigen: 'La Paz'),
      tarifaDisponible: false,
    );
    final submit = find.text('CREAR SOLICITUD');
    await tester.ensureVisible(submit);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Verifica tu Solicitud'), findsNothing);
    expect(
      find.text(
        'Espera una tarifa disponible para el origen, destino y modalidad seleccionados.',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Una respuesta GPS tardia no reemplaza la seleccion manual', (
    tester,
  ) async {
    final gps = _DelayedGps();
    await _open(tester, gps);
    await _chooseOrigin(tester, 'Tarija');
    gps.department.complete('La Paz');
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.state<FormFieldState<String>>(_origin).value, 'Tarija');
    expect(tester.state<FormFieldState<String>>(_origin).validate(), isTrue);
    expect(find.text('Origen detectado: La Paz'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Restaura el origen del borrador sin solicitar GPS', (
    tester,
  ) async {
    final gps = _DisabledGps();
    await _open(
      tester,
      gps,
      draft: _draft.copyWith(paisOrigen: 'Beni'),
      rutaEsperada: (origenId: 7, destinoId: 1),
    );
    expect(tester.state<FormFieldState<String>>(_origin).value, 'Beni');
    expect(find.text('Trinidad'), findsWidgets);
    await tester.ensureVisible(_origin);
    await tester.tap(_origin);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Sucre'), findsWidgets);
    expect(find.text('Cobija'), findsWidgets);
    expect(find.text('Pando'), findsNothing);
    expect(find.text('Chuquisaca'), findsNothing);
    expect(gps.calls, 0);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
