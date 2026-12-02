/// El formulario actual cotiza un paquete de 1 kg (peso1).
class TarifaDeliveryExpress {
  final int origenId;
  final int destinoId;
  final int servicioExtraId;
  final num precioPeso1;

  const TarifaDeliveryExpress({
    required this.origenId,
    required this.destinoId,
    required this.servicioExtraId,
    required this.precioPeso1,
  });

  factory TarifaDeliveryExpress.fromJson(Map<String, dynamic> json) {
    int id(String field, String relation) {
      final nested = json[relation];
      final value = json[field] ?? (nested is Map ? nested['id'] : null);
      final parsed = int.tryParse('$value');
      if (parsed == null || parsed <= 0) {
        throw FormatException('Identificador inválido: $field');
      }
      return parsed;
    }

    final precio = num.tryParse('${json['peso1']}');
    if (precio == null || !precio.isFinite || precio <= 0) {
      throw const FormatException('peso1 inválido');
    }
    return TarifaDeliveryExpress(
      origenId: id('origen_id', 'origen'),
      destinoId: id('destino_id', 'destino'),
      servicioExtraId: id('servicio_extra_id', 'servicio_extra'),
      precioPeso1: precio,
    );
  }
}
