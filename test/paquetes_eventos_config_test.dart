import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proyco/config/api_config.dart';
import 'package:proyco/repositories/paquete_eventos_repository_api.dart';

void main() {
  const base = 'https://example.test:18100';

  void configure(String settings) {
    dotenv.testLoad(fileInput: 'API_BASE_URL_DEVELOPMENT=$base\n$settings');
  }

  test(
    'Resuelve rutas relativas y usa la ruta predeterminada si esta vacia',
    () {
      for (final path in [
        '',
        '/api/paquetes-eventos',
        'api/paquetes-eventos',
      ]) {
        configure('API_PAQUETES_EVENTOS_PATH=$path');
        expect(ApiConfig.paquetesEventosUrl, '$base/api/paquetes-eventos');
      }
    },
  );

  test('Acepta URL absoluta en PATH sin duplicar dominio ni puerto', () {
    configure('API_PAQUETES_EVENTOS_PATH=$base/api/paquetes-eventos');
    expect(ApiConfig.paquetesEventosUrl, '$base/api/paquetes-eventos');
    expect(Uri.parse(ApiConfig.paquetesEventosUrl).port, 18100);
  });

  test('La URL explicita tiene prioridad sobre la ruta y la base', () {
    configure('''
API_PAQUETES_EVENTOS_PATH=/otra-ruta
API_PAQUETES_EVENTOS_URL=https://override.test/api/paquetes-eventos
''');
    expect(
      ApiConfig.paquetesEventosUrl,
      'https://override.test/api/paquetes-eventos',
    );
  });

  test('Envia GET a eventos con token de eventos y paginacion', () async {
    configure('''
API_PAQUETES_EVENTOS_PATH=$base/api/paquetes-eventos
API_PAQUETES_EVENTOS_TOKEN=events-test-token
''');
    final repository = PaqueteEventosRepositoryApi(
      baseUrl: ApiConfig.baseUrl,
      endpoint: ApiConfig.paquetesEventosUrl,
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.origin, base);
        expect(request.url.path, '/api/paquetes-eventos');
        expect(request.url.queryParameters, {'per_page': '50', 'page': '1'});
        expect(request.headers['Authorization'], 'Bearer events-test-token');
        return http.Response('{"data":[]}', 200);
      }),
    );
    expect(await repository.obtenerEventos(), isEmpty);
  });
}
