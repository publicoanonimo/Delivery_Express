import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../exceptions/app_exception.dart';
import '../models/tarifa_delivery_express.dart';
import '../repositories/tarifario_repository.dart';
import '../repositories/tarifario_repository_api.dart';

final tarifarioRepositoryProvider = Provider<TarifarioRepository>((ref) {
  final client = crearClienteTarifario();
  ref.onDispose(client.close);
  return TarifarioRepositoryApi(
    endpoint: ApiConfig.tarifarioDeliveryExpressUrl,
    token: ApiConfig.tarifarioDeliveryExpressToken,
    client: client,
  );
});

typedef RutaTarifario = ({int origenId, int destinoId});
final tarifasRutaProvider = FutureProvider.autoDispose
    .family<List<TarifaDeliveryExpress>, RutaTarifario>((ref, ruta) {
      return ref
          .watch(tarifarioRepositoryProvider)
          .obtenerTarifas(origenId: ruta.origenId, destinoId: ruta.destinoId);
    });

num? precioParaServicio(
  List<TarifaDeliveryExpress> tarifas, {
  required int origenId,
  required int destinoId,
  required int servicioExtraId,
}) {
  final matches = tarifas
      .where(
        (t) =>
            t.origenId == origenId &&
            t.destinoId == destinoId &&
            t.servicioExtraId == servicioExtraId,
      )
      .toList();
  if (matches.length > 1) {
    throw const ServerException(
      'La API devolvió más de una tarifa para esta modalidad.',
    );
  }
  return matches.isEmpty ? null : matches.single.precioPeso1;
}
