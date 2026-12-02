import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  static String normalizarCiudadParaComparacion(String value) {
    final text = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-záéíóúüñ\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .normalize();
    return text;
  }

  static String? coincidirCiudadConOpciones(
    String ciudadDetectada,
    List<String> opcionesValidas,
  ) {
    final ciudadNormalizada = normalizarCiudadParaComparacion(ciudadDetectada);
    if (ciudadNormalizada.isEmpty) return null;

    for (final opcion in opcionesValidas) {
      final opcionNormalizada = normalizarCiudadParaComparacion(opcion);
      if (ciudadNormalizada == opcionNormalizada) {
        return opcion;
      }
      if (ciudadNormalizada.contains(opcionNormalizada) ||
          opcionNormalizada.contains(ciudadNormalizada)) {
        return opcion;
      }
    }

    return null;
  }

  Future<Position?> obtenerUbicacionActual() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceDisabledException(
        'GPS desactivado. Actívalo para detectar tu ubicación automáticamente.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationPermissionDeniedForeverException(
        'Se denegó el permiso de ubicación de forma permanente. Actívalo en Ajustes para usar esta función.',
      );
    }

    if (permission == LocationPermission.denied) {
      throw const LocationPermissionDeniedException(
        'No se concedió permiso de ubicación. Puedes continuar manualmente.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  Future<String?> obtenerCiudadDesdeCoordenadas(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      final place = placemarks.firstOrNull;
      if (place == null) return null;

      final ciudad =
          [
                place.locality,
                place.subAdministrativeArea,
                place.administrativeArea,
              ]
              .whereType<String>()
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .firstWhere((e) => e.isNotEmpty, orElse: () => '');

      return ciudad.isNotEmpty ? ciudad : null;
    } catch (_) {
      return null;
    }
  }

  Future<String?> obtenerDepartamentoDesdeCoordenadas(
    double lat,
    double lng,
  ) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      final place = placemarks.firstOrNull;
      if (place == null) return null;

      final departamento = place.administrativeArea?.trim();
      return departamento == null || departamento.isEmpty ? null : departamento;
    } catch (_) {
      return null;
    }
  }

  Future<String?> obtenerDireccionCompleta(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      final place = placemarks.firstOrNull;
      if (place == null) return null;

      final parts =
          [
                place.street,
                place.subLocality,
                place.locality,
                place.subAdministrativeArea,
                place.administrativeArea,
              ]
              .whereType<String>()
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();

      return parts.isEmpty ? null : parts.join(', ');
    } catch (_) {
      return null;
    }
  }
}

class LocationServiceDisabledException implements Exception {
  final String message;
  const LocationServiceDisabledException(this.message);

  @override
  String toString() => message;
}

class LocationPermissionDeniedException implements Exception {
  final String message;
  const LocationPermissionDeniedException(this.message);

  @override
  String toString() => message;
}

class LocationPermissionDeniedForeverException implements Exception {
  final String message;
  const LocationPermissionDeniedForeverException(this.message);

  @override
  String toString() => message;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

extension on String {
  String normalize() => replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n')
      .replaceAll('Á', 'a')
      .replaceAll('É', 'e')
      .replaceAll('Í', 'i')
      .replaceAll('Ó', 'o')
      .replaceAll('Ú', 'u')
      .replaceAll('Ü', 'u')
      .replaceAll('Ñ', 'n');
}
