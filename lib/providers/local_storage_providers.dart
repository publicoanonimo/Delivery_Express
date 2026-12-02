import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/historial_cache_service.dart';
import '../services/codigo_verificacion_service.dart';
import '../services/session_service.dart';

final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService();
});

final historialCacheServiceProvider = Provider<HistorialCacheService>((ref) {
  return HistorialCacheService();
});

final codigoVerificacionServiceProvider = Provider<CodigoVerificacionService>((
  ref,
) {
  return CodigoVerificacionService();
});
