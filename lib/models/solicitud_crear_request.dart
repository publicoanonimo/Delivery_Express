import '../services/shipping_catalog.dart';
import 'cliente_model.dart';

class SolicitudCrearRequest {
  final int clienteId;
  final int servicioExtraId;
  final bool pagoDestinatario;
  final num? precioBase;
  final String origen;
  final int destinoId;
  final String? destinoNombre;
  final double peso;
  final int cantidad;
  final String contenido;
  final String nombreRemitente;
  final String carnet;
  final String telefonoRemitente;
  final String nombreDestinatario;
  final String telefonoDestinatario;
  final String direccionRecojo;
  final String direccionEntrega;

  const SolicitudCrearRequest({
    required this.clienteId,
    this.servicioExtraId = 1,
    this.pagoDestinatario = false,
    this.precioBase,
    required this.origen,
    required this.destinoId,
    this.destinoNombre,
    required this.peso,
    required this.cantidad,
    required this.contenido,
    required this.nombreRemitente,
    required this.carnet,
    required this.telefonoRemitente,
    required this.nombreDestinatario,
    required this.telefonoDestinatario,
    required this.direccionRecojo,
    required this.direccionEntrega,
  });

  factory SolicitudCrearRequest.fromRegisteredClient({
    required int clienteId,
    required ClienteModel cliente,
    required int servicioExtraId,
    bool pagoDestinatario = false,
    required num precioBase,
    required String origen,
    required int destinoId,
    String? destinoNombre,
    required double peso,
    required int cantidad,
    required String contenido,
    required String nombreDestinatario,
    required String telefonoDestinatario,
    required String telefonoRemitente,
    required String direccionEntrega,
  }) {
    return SolicitudCrearRequest(
      clienteId: clienteId,
      servicioExtraId: servicioExtraId,
      pagoDestinatario: pagoDestinatario,
      precioBase: precioBase,
      origen: origen,
      destinoId: destinoId,
      destinoNombre: destinoNombre,
      peso: peso,
      cantidad: cantidad,
      contenido: contenido,
      nombreRemitente: cliente.nombreCompleto,
      carnet: cliente.numeroCarnet ?? cliente.ci,
      telefonoRemitente: telefonoRemitente,
      nombreDestinatario: nombreDestinatario,
      telefonoDestinatario: telefonoDestinatario,
      direccionRecojo: cliente.direccion,
      direccionEntrega: direccionEntrega,
    );
  }

  num? get precioSobrecargo {
    final base = precioBase;
    if (!pagoDestinatario || base == null) return null;
    return ShippingCatalog.totalCotizado(base, pagoDestinatario: true);
  }

  Map<String, dynamic> toJson() {
    final conRecargo = precioSobrecargo;
    final total = conRecargo ?? precioBase;
    final pesoValidado = double.parse(peso.toStringAsFixed(2));

    return {
      'cliente_id': clienteId,
      'servicio_extra_id': servicioExtraId,
      if (total != null) 'precio': double.parse(total.toStringAsFixed(2)),
      'precio_sobrecargo': ?conRecargo,
      if (pagoDestinatario) ...{
        'pago_destinatario': true,
        'recargo_pago_destino': ShippingCatalog.recargoPagoDestino,
      },
      'origen': origen,
      'destino_id': destinoId,
      if (destinoNombre != null && destinoNombre!.trim().isNotEmpty)
        'destino': destinoNombre!.trim(),
      'peso': pesoValidado,
      'peso_kg': pesoValidado,
      'peso_estimado': pesoValidado,
      'cantidad': cantidad,
      'contenido': contenido,
      'nombre_remitente': nombreRemitente,
      'carnet': carnet,
      'telefono_remitente': telefonoRemitente,
      'nombre_destinatario': nombreDestinatario,
      'telefono_destinatario': telefonoDestinatario,
      'direccion_recojo': direccionRecojo,
      'direccion_entrega': direccionEntrega,
    };
  }
}
