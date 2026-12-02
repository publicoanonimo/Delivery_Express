import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyco/exceptions/app_exception.dart';
import 'package:proyco/models/tarifa_delivery_express.dart';
import 'package:proyco/providers/tarifario_provider.dart';
import 'package:proyco/repositories/tarifario_repository_api.dart';
import 'package:proyco/repositories/pago_demo_repository.dart';

Map<String, dynamic> row({int servicio = 1, String precio = '25.75'}) => {
  'origen_id': 4,
  'destino_id': 6,
  'servicio_extra_id': servicio,
  'peso1': precio,
};

void main() {
  test(
    'GET usa Bearer y filtros documentados; selecciona modalidad con decimales',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/tarifarios/delivery-express');
        expect(request.url.queryParameters, {
          'origen_id': '4',
          'destino_id': '6',
        });
        expect(request.headers['Authorization'], 'Bearer prueba');
        expect(request.headers['Accept'], 'application/json');
        expect(request.body, isEmpty);
        return http.Response(
          jsonEncode({
            'data': [row(), row(servicio: 10, precio: '30.50')],
          }),
          200,
        );
      });
      addTearDown(client.close);
      final repo = TarifarioRepositoryApi(
        endpoint: 'https://example.test/api/tarifarios/delivery-express',
        token: 'prueba',
        client: client,
      );
      final tarifas = await repo.obtenerTarifas(origenId: 4, destinoId: 6);
      expect(
        precioParaServicio(
          tarifas,
          origenId: 4,
          destinoId: 6,
          servicioExtraId: 10,
        ),
        30.5,
      );
      expect(
        precioParaServicio(
          tarifas,
          origenId: 4,
          destinoId: 6,
          servicioExtraId: 2,
        ),
        isNull,
      );
      expect(
        precioParaServicio(
          tarifas,
          origenId: 5,
          destinoId: 1,
          servicioExtraId: 1,
        ),
        isNull,
      );
      final pago = await PagoDemoRepositoryLocal().generarQr(25.75);
      expect(Uri.parse(pago.contenidoQr).queryParameters['monto'], '25.75');
    },
  );

  test('acepta IDs de relaciones y rechaza importes inválidos o ambiguos', () {
    final tarifa = TarifaDeliveryExpress.fromJson({
      'origen': {'id': 4, 'nombre_origen': 'LA PAZ'},
      'destino': {'id': 6, 'nombre_destino': 'CHUQUISACA'},
      'servicio_extra': {'id': 1},
      'peso1': 18,
    });
    expect(tarifa.precioPeso1, 18);
    for (final precio in ['-1', 'NaN', 'Infinity', 'desconocido', '0']) {
      expect(
        () => TarifaDeliveryExpress.fromJson(row(precio: precio)),
        throwsFormatException,
      );
    }
    expect(
      () => precioParaServicio(
        [tarifa, tarifa],
        origenId: 4,
        destinoId: 6,
        servicioExtraId: 1,
      ),
      throwsA(isA<ServerException>()),
    );
  });

  test('sin credencial no realiza peticiones', () async {
    final client = MockClient((_) async => fail('No debe llamar a HTTP'));
    addTearDown(client.close);
    final repo = TarifarioRepositoryApi(
      endpoint: 'https://example.test',
      token: '',
      client: client,
    );
    await expectLater(
      repo.obtenerTarifas(origenId: 4, destinoId: 6),
      throwsA(isA<ValidationException>()),
    );
  });

  for (final status in [401, 403, 500, 200]) {
    test('maneja respuesta $status sin inventar tarifa', () async {
      final client = MockClient((_) async => http.Response('invalid', status));
      addTearDown(client.close);
      final repo = TarifarioRepositoryApi(
        endpoint: 'https://example.test',
        token: 'prueba',
        client: client,
      );
      await expectLater(
        repo.obtenerTarifas(origenId: 4, destinoId: 6),
        throwsA(isA<AppException>()),
      );
    });
  }

  test('lista vacía mantiene ruta sin tarifa', () async {
    final client = MockClient((_) async => http.Response('{"data": []}', 200));
    addTearDown(client.close);
    final repo = TarifarioRepositoryApi(
      endpoint: 'https://example.test',
      token: 'prueba',
      client: client,
    );
    expect(await repo.obtenerTarifas(origenId: 4, destinoId: 6), isEmpty);
  });
}
