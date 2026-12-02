import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../repositories/paquete_eventos_repository.dart';
import '../repositories/paquete_eventos_repository_api.dart';

final paqueteEventosRepositoryProvider = Provider<PaqueteEventosRepository>((
  ref,
) {
  return PaqueteEventosRepositoryApi(
    baseUrl: ApiConfig.baseUrl,
    endpoint: ApiConfig.paquetesEventosUrl,
  );
});
