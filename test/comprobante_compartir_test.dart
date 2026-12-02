import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyco/models/solicitud_model.dart';
import 'package:proyco/services/comprobante_pdf_service.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('En Android comparte el PDF en el menú general por defecto', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final temp = await Directory.systemTemp.createTemp('proyco-share-');
    addTearDown(() => temp.delete(recursive: true));

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const path = MethodChannel('plugins.flutter.io/path_provider');
    const share = MethodChannel('dev.fluttercommunity.plus/share');
    const whatsapp = MethodChannel(
      'bo.gob.correos.deliveryexpress/whatsapp_share',
    );
    messenger.setMockMethodCallHandler(path, (_) async => temp.path);
    messenger.setMockMethodCallHandler(whatsapp, (_) async {
      fail('Compartir desde Historial debe usar el menú general.');
    });
    final llamadas = <MethodCall>[];
    messenger.setMockMethodCallHandler(share, (call) async {
      llamadas.add(call);
      return '';
    });
    addTearDown(() {
      for (final channel in [path, share, whatsapp]) {
        messenger.setMockMethodCallHandler(channel, null);
      }
    });

    final result = await ComprobantePdfService.compartir(
      SolicitudModel(
        codigoSolicitud: 'BO-186',
        origen: 'La Paz',
        destinoNombre: 'Chuquisaca',
        peso: 1,
      ),
    );

    expect(result.status, ShareResultStatus.dismissed);
    final call = llamadas.single;
    expect(call.method, 'share');
    expect(call.arguments['mimeTypes'], ['application/pdf']);
    final archivo = File((call.arguments['paths'] as List).single as String);
    expect(archivo.path, endsWith('BO-186.pdf'));
    expect(String.fromCharCodes((await archivo.readAsBytes()).take(4)), '%PDF');
  });
}
