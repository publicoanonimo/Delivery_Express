class SolicitudModel {
  final int id;
  final String codigoSolicitud;
  final String origen;
  final String contenido;
  final int cantidad;
  final double? peso;
  final double precio;
  final String nombreRemitente;
  final String carnet;
  final String telefonoRemitente;
  final String nombreDestinatario;
  final String telefonoDestinatario;
  final String direccion;
  final String ciudad;
  final String direccionRecojo;
  final String barcode;
  final bool pagoDestinatario;
  final bool paqueteMuyGrande;
  final String? observacion;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String estado;
  final int estadoId;
  final String? servicioNombre;
  final String destinoNombre;

  SolicitudModel({
    this.id = 0,
    this.codigoSolicitud = '',
    required this.origen,
    String contenido = '',
    this.cantidad = 0,
    required this.peso,
    this.precio = 0,
    this.nombreRemitente = '',
    this.carnet = '',
    this.telefonoRemitente = '',
    String nombreDestinatario = '',
    this.telefonoDestinatario = '',
    this.direccion = '',
    this.ciudad = '',
    this.direccionRecojo = '',
    this.barcode = '',
    this.pagoDestinatario = false,
    this.paqueteMuyGrande = false,
    this.observacion,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.estado = 'pendiente',
    this.estadoId = 0,
    this.servicioNombre,
    String destinoNombre = '',
    String? destino,
    String? descripcionPaquete,
    String? destinatario,
    DateTime? fechaCreacion,
  }) : createdAt = createdAt ?? fechaCreacion ?? DateTime.now(),
       updatedAt = updatedAt ?? createdAt ?? fechaCreacion ?? DateTime.now(),
       destinoNombre = destinoNombre.isNotEmpty ? destinoNombre : destino ?? '',
       contenido = contenido.isNotEmpty ? contenido : descripcionPaquete ?? '',
       nombreDestinatario = nombreDestinatario.isNotEmpty
           ? nombreDestinatario
           : destinatario ?? '';

  String get destino => destinoNombre;
  String get descripcionPaquete => contenido;
  String get destinatario => nombreDestinatario;
  DateTime get fechaCreacion => createdAt;

  factory SolicitudModel.fromJson(Map<String, dynamic> json) {
    final estadoRegistro = json['estado_registro'] as Map?;
    final servicio = json['servicio_extra'] as Map?;
    final destino = json['destino'] as Map?;
    final createdAt = DateTime.parse(json['created_at'].toString());
    final updatedAt = DateTime.parse(json['updated_at'].toString());
    final pesoRaw =
        [
          json['peso'],
          json['peso_kg'],
          json['peso_estimado'],
          json['peso_est'],
        ].firstWhere(
          (value) => value != null && value.toString().trim().isNotEmpty,
          orElse: () => null,
        );

    return SolicitudModel(
      id: int.tryParse('${json['id']}') ?? 0,
      codigoSolicitud: json['codigo_solicitud']?.toString() ?? '',
      origen: json['origen']?.toString() ?? '',
      contenido: json['contenido']?.toString() ?? '',
      cantidad: int.tryParse('${json['cantidad']}') ?? 0,
      peso: pesoRaw == null
          ? null
          : pesoRaw is num
          ? pesoRaw.toDouble()
          : double.tryParse(pesoRaw.toString()),
      precio: json['precio'] is num
          ? (json['precio'] as num).toDouble()
          : double.tryParse('${json['precio']}') ?? 0.0,
      nombreRemitente: json['nombre_remitente']?.toString() ?? '',
      carnet: json['carnet']?.toString() ?? '',
      telefonoRemitente: json['telefono_remitente']?.toString() ?? '',
      nombreDestinatario: json['nombre_destinatario']?.toString() ?? '',
      telefonoDestinatario: json['telefono_destinatario']?.toString() ?? '',
      direccion: json['direccion']?.toString() ?? '',
      ciudad: json['ciudad']?.toString() ?? '',
      direccionRecojo: json['direccion_recojo']?.toString() ?? '',
      barcode: json['barcode']?.toString() ?? '',
      pagoDestinatario: json['pago_destinatario'] == true,
      paqueteMuyGrande: json['paquete_muy_grande'] == true,
      observacion: json['observacion']?.toString(),
      createdAt: createdAt,
      updatedAt: updatedAt,
      estado: estadoRegistro?['nombre_estado']?.toString() ?? 'pendiente',
      estadoId: int.tryParse('${estadoRegistro?['id'] ?? 0}') ?? 0,
      servicioNombre: servicio?['nombre']?.toString(),
      destinoNombre: destino?['nombre_destino']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'codigo_solicitud': codigoSolicitud,
      'origen': origen,
      'contenido': contenido,
      'cantidad': cantidad,
      'peso': peso,
      'precio': precio,
      'nombre_remitente': nombreRemitente,
      'carnet': carnet,
      'telefono_remitente': telefonoRemitente,
      'nombre_destinatario': nombreDestinatario,
      'telefono_destinatario': telefonoDestinatario,
      'direccion': direccion,
      'ciudad': ciudad,
      'direccion_recojo': direccionRecojo,
      'barcode': barcode,
      'pago_destinatario': pagoDestinatario,
      'paquete_muy_grande': paqueteMuyGrande,
      'observacion': observacion,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'estado_registro': {'id': estadoId, 'nombre_estado': estado},
      'servicio_extra': servicioNombre == null
          ? null
          : {'nombre': servicioNombre},
      'destino': {'nombre_destino': destinoNombre},
    };
  }
}

enum EstadoSolicitud {
  solicitudEnviada,
  almacen,
  cartero,
  ventanilla,
  transito,
  recibido,
  entregado,
  devolucion,
  cancelado,
  desconocido,
}

abstract final class SolicitudEstadoMapping {
  static EstadoSolicitud mapearEstado(String nombreEstado) {
    final normalizado = nombreEstado.trim().toUpperCase();
    if (normalizado.contains('CANCEL')) return EstadoSolicitud.cancelado;
    if (normalizado.contains('DEVOLUCION') ||
        normalizado.contains('DEVOLUCIÓN')) {
      return EstadoSolicitud.devolucion;
    }
    if (normalizado.contains('ENTREGAD')) return EstadoSolicitud.entregado;
    if (normalizado.contains('RECIBIDO')) {
      return EstadoSolicitud.recibido;
    }
    if (normalizado.contains('TRANSITO') || normalizado.contains('TRÁNSITO')) {
      return EstadoSolicitud.transito;
    }
    if (normalizado.contains('ALMACEN') || normalizado.contains('ALMACÉN')) {
      return EstadoSolicitud.almacen;
    }
    if (normalizado.contains('CARTERO')) return EstadoSolicitud.cartero;
    if (normalizado.contains('VENTANILLA')) return EstadoSolicitud.ventanilla;
    if (normalizado.contains('SOLICITUD')) {
      return EstadoSolicitud.solicitudEnviada;
    }
    return EstadoSolicitud.desconocido;
  }

  static EstadoSolicitud categoria(String estado) => mapearEstado(estado);
}
