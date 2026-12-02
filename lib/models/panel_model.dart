import 'solicitud_model.dart';

class PanelData {
  final int solicitudesActivas;
  final int entregadas;
  final int pendientes;
  final int enReparto;
  final int canceladas;
  final int otros;
  final String ultimaActualizacion;

  const PanelData({
    required this.solicitudesActivas,
    required this.entregadas,
    required this.pendientes,
    this.enReparto = 0,
    required this.canceladas,
    this.otros = 0,
    required this.ultimaActualizacion,
  });

  factory PanelData.fromJson(Map<String, dynamic> json) {
    return PanelData(
      solicitudesActivas: json['solicitudesActivas'] as int? ?? 0,
      entregadas: json['entregadas'] as int? ?? 0,
      pendientes: json['pendientes'] as int? ?? 0,
      enReparto: json['enReparto'] as int? ?? 0,
      canceladas: json['canceladas'] as int? ?? 0,
      otros: json['otros'] as int? ?? 0,
      ultimaActualizacion:
          json['ultimaActualizacion'] as String? ?? 'No hay actualizaciones',
    );
  }

  factory PanelData.fromSolicitudList(List<SolicitudModel> solicitudes) {
    final estados = solicitudes
        .map((item) => SolicitudEstadoMapping.mapearEstado(item.estado))
        .toList();
    final enReparto = estados
        .where(
          (item) =>
              item == EstadoSolicitud.cartero ||
              item == EstadoSolicitud.ventanilla,
        )
        .length;
    final canceladas = estados
        .where(
          (item) =>
              item == EstadoSolicitud.cancelado ||
              item == EstadoSolicitud.devolucion,
        )
        .length;
    final pendientes = estados
        .where((item) => item == EstadoSolicitud.solicitudEnviada)
        .length;
    final enTransito = estados
        .where(
          (item) =>
              item == EstadoSolicitud.almacen ||
              item == EstadoSolicitud.transito ||
              item == EstadoSolicitud.recibido,
        )
        .length;
    final entregadas = estados
        .where((item) => item == EstadoSolicitud.entregado)
        .length;
    final otros = estados
        .where((item) => item == EstadoSolicitud.desconocido)
        .length;
    final ultimas = solicitudes.toList()
      ..sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));

    return PanelData(
      solicitudesActivas: pendientes + enTransito + enReparto,
      entregadas: entregadas,
      pendientes: pendientes,
      enReparto: enReparto,
      canceladas: canceladas,
      otros: otros,
      ultimaActualizacion: ultimas.isNotEmpty
          ? 'Última solicitud: ${ultimas.first.destinatario} - ${ultimas.first.estado}'
          : 'No hay solicitudes recientes',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'solicitudesActivas': solicitudesActivas,
      'entregadas': entregadas,
      'pendientes': pendientes,
      'enReparto': enReparto,
      'canceladas': canceladas,
      'otros': otros,
      'ultimaActualizacion': ultimaActualizacion,
    };
  }
}
