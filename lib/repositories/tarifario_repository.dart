import '../models/tarifa_delivery_express.dart';

abstract class TarifarioRepository {
  Future<List<TarifaDeliveryExpress>> obtenerTarifas({
    required int origenId,
    required int destinoId,
  });
}
