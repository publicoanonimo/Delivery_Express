import '../models/solicitud_model.dart';

String packageStatusKey(SolicitudModel solicitud) =>
    solicitud.id != 0 ? solicitud.id.toString() : solicitud.codigoSolicitud;

Map<String, String> packageStatusSnapshot(
  Iterable<SolicitudModel> solicitudes,
) {
  final snapshot = <String, String>{};
  for (final solicitud in solicitudes) {
    final key = packageStatusKey(solicitud);
    if (key.isEmpty) continue;
    snapshot[key] = solicitud.estado.trim();
  }
  return snapshot;
}

List<SolicitudModel> changedPackageStatuses(
  Map<String, String> previous,
  Iterable<SolicitudModel> current,
) => current
    .where((solicitud) {
      final key = packageStatusKey(solicitud);
      return key.isNotEmpty &&
          previous.containsKey(key) &&
          previous[key] != solicitud.estado.trim();
    })
    .toList(growable: false);
