import '../models/solicitud_model.dart';

const historyStatusFilters = [
  'Todos',
  'Pendiente',
  'Almacén',
  'En tránsito',
  'Ventanilla',
  'Cancelado',
];

const historyDepartmentFilters = [
  'Todos',
  'La Paz',
  'Santa Cruz',
  'Cochabamba',
  'Chuquisaca',
  'Oruro',
  'Potosí',
  'Tarija',
  'Beni',
  'Pando',
];

List<SolicitudModel> filterHistory(
  Iterable<SolicitudModel> solicitudes, {
  required String query,
  required String statusFilter,
  String departmentFilter = 'Todos',
}) {
  final normalizedQuery = query.trim().toLowerCase();
  return solicitudes
      .where((solicitud) {
        final matchesQuery =
            normalizedQuery.isEmpty ||
            <String>[
              solicitud.codigoSolicitud,
              solicitud.id.toString(),
              solicitud.barcode,
              solicitud.origen,
              solicitud.destino,
              solicitud.destinatario,
              solicitud.estado,
            ].any((value) => value.toLowerCase().contains(normalizedQuery));
        final matchesStatus =
            statusFilter == 'Todos' ||
            _statusLabel(solicitud.estado) == statusFilter ||
            (statusFilter == 'Otros' &&
                SolicitudEstadoMapping.categoria(solicitud.estado) ==
                    EstadoSolicitud.desconocido);
        final matchesDepartment =
            departmentFilter == 'Todos' ||
            <String>[solicitud.origen, solicitud.destino, solicitud.ciudad].any(
              (location) =>
                  _normalizeDepartment(location) ==
                  _normalizeDepartment(departmentFilter),
            );
        return matchesQuery && matchesStatus && matchesDepartment;
      })
      .toList(growable: false);
}

String _normalizeDepartment(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll(RegExp(r'\s+'), ' ');

String _statusLabel(String status) {
  switch (SolicitudEstadoMapping.categoria(status)) {
    case EstadoSolicitud.solicitudEnviada:
      return 'Pendiente';
    case EstadoSolicitud.almacen:
      return 'Almacén';
    case EstadoSolicitud.transito:
      return 'En tránsito';
    case EstadoSolicitud.recibido:
      return 'Recibido';
    case EstadoSolicitud.entregado:
      return 'Entregado';
    case EstadoSolicitud.cartero:
      return 'Cartero';
    case EstadoSolicitud.ventanilla:
      return 'Ventanilla';
    case EstadoSolicitud.devolucion:
      return 'Devolución';
    case EstadoSolicitud.cancelado:
      return 'Cancelado';
    case EstadoSolicitud.desconocido:
      return 'Otros';
  }
}
