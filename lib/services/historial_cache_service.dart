import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/solicitud_model.dart';
import '../storage/storage_keys.dart';

class CachedHistorial {
  final List<SolicitudModel> solicitudes;
  final DateTime updatedAt;

  const CachedHistorial({required this.solicitudes, required this.updatedAt});
}

/// Guarda y recupera la caché del historial sin depender del estado de la interfaz.
class HistorialCacheService {
  Future<void> save(String clienteId, List<SolicitudModel> solicitudes) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = jsonEncode(solicitudes.map((item) => item.toJson()).toList());
    await preferences.setString(StorageKeys.cachedHistorial(clienteId), encoded);
    await preferences.setString(
      StorageKeys.ultimaActualizacionHistorial(clienteId),
      DateTime.now().toIso8601String(),
    );
  }

  Future<CachedHistorial?> read(String clienteId) async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(StorageKeys.cachedHistorial(clienteId));
    final timestamp = preferences.getString(
      StorageKeys.ultimaActualizacionHistorial(clienteId),
    );
    if (encoded == null || timestamp == null) return null;

    try {
      final decoded = jsonDecode(encoded) as List<dynamic>;
      final updatedAt = DateTime.parse(timestamp);
      return CachedHistorial(
        solicitudes: decoded
            .map(
              (item) => SolicitudModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList(),
        updatedAt: updatedAt,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
