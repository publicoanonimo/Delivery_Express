import 'solicitud_model.dart';

class PaqueteEventoModel {
  final String nombre;
  final String detalle;
  final DateTime? fecha;
  final Map<String, dynamic> raw;

  const PaqueteEventoModel({
    required this.nombre,
    required this.detalle,
    required this.fecha,
    required this.raw,
  });

  factory PaqueteEventoModel.fromJson(Map<String, dynamic> json) {
    final nestedEvent = _asMap(json['evento']);
    final rawDate =
        json['fecha'] ??
        json['fecha_evento'] ??
        json['created_at'] ??
        json['createdAt'];
    return PaqueteEventoModel(
      nombre:
          (json['nombre'] ??
                  json['estado'] ??
                  json['titulo'] ??
                  nestedEvent?['nombre'] ??
                  nestedEvent?['name'] ??
                  '')
              .toString()
              .trim(),
      detalle:
          (json['detalle'] ??
                  json['description'] ??
                  nestedEvent?['detalle'] ??
                  nestedEvent?['description'] ??
                  json['nombre'] ??
                  '')
              .toString()
              .trim(),
      fecha: _parseDate(rawDate),
      raw: Map<String, dynamic>.unmodifiable(json),
    );
  }

  bool perteneceASolicitud(SolicitudModel solicitud) {
    final packageCodes = {
      solicitud.codigoSolicitud.trim().toLowerCase(),
      solicitud.barcode.trim().toLowerCase(),
    }..removeWhere((code) => code.isEmpty);
    final packageIds = <String>{};
    if (solicitud.id > 0) packageIds.add(solicitud.id.toString());

    if (_containsPackageReference(raw, packageCodes, packageIds)) return true;
    if (packageCodes.any((code) => detalle.toLowerCase().contains(code))) {
      return true;
    }
    return packageCodes.any((code) => nombre.toLowerCase().contains(code));
  }
}

bool _containsPackageReference(
  Object? value,
  Set<String> packageCodes,
  Set<String> packageIds, {
  bool insidePackage = false,
}) {
  if (value is! Map) return false;

  for (final entry in value.entries) {
    final key = entry.key.toString().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    final child = entry.value;
    final isPackageObject = const {
      'paquete',
      'package',
      'solicitud',
      'shipment',
      'guia',
    }.contains(key);
    final isCodeReference = const {
      'codigorelacionado',
      'codigopaquete',
      'codigosolicitud',
      'barcode',
      'trackingcode',
      'trackingnumber',
      'numeroguia',
    }.contains(key);
    final isIdReference = const {
      'paqueteid',
      'idpaquete',
      'solicitudid',
      'idsolicitud',
    }.contains(key);

    if (isCodeReference ||
        (insidePackage && const {'codigo', 'code'}.contains(key))) {
      final candidate = child?.toString().trim().toLowerCase() ?? '';
      if (packageCodes.contains(candidate)) return true;
      if (key == 'codigorelacionado' && packageIds.contains(candidate)) {
        return true;
      }
    }
    if (isIdReference || (insidePackage && key == 'id')) {
      final candidate = child?.toString().trim() ?? '';
      if (packageIds.contains(candidate)) return true;
    }
    if (isPackageObject &&
        _containsPackageReference(
          child,
          packageCodes,
          packageIds,
          insidePackage: true,
        )) {
      return true;
    }
  }
  return false;
}

Map<String, dynamic>? _asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

DateTime? _parseDate(dynamic value) {
  if (value is DateTime) return value;
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

List<PaqueteEventoModel> parsePaqueteEventos(dynamic payload) {
  final list = _findEventList(payload);
  if (list == null) {
    throw const FormatException(
      'La respuesta de eventos no contiene una lista.',
    );
  }

  final parsedEvents = <PaqueteEventoModel>[];
  for (final item in list.whereType<Map>()) {
    final package = Map<String, dynamic>.from(item);
    final nestedEvents = package['eventos'];
    if (nestedEvents is! List) {
      parsedEvents.add(PaqueteEventoModel.fromJson(package));
      continue;
    }

    final packageReference = <String, dynamic>{
      if (package['id'] != null) 'id': package['id'],
      if (package['codigo'] != null) 'codigo': package['codigo'],
    };
    for (final event in nestedEvents.whereType<Map>()) {
      final eventData = Map<String, dynamic>.from(event);
      final existingPackage = _asMap(eventData['paquete']);
      eventData['paquete'] = {...?existingPackage, ...packageReference};
      parsedEvents.add(PaqueteEventoModel.fromJson(eventData));
    }
  }
  return parsedEvents;
}

List<dynamic>? _findEventList(dynamic value) {
  if (value is List) return value;
  final map = _asMap(value);
  if (map == null) return null;
  for (final key in const [
    'data',
    'eventos',
    'events',
    'paquetes_eventos',
    'resultados',
  ]) {
    final result = _findEventList(map[key]);
    if (result != null) return result;
  }
  return null;
}
