import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../repositories/correo_repository.dart';
import '../repositories/correo_repository_api.dart';

final correoRepositoryProvider = Provider<CorreoRepository>((ref) {
  return CorreoRepositoryApi(baseUrl: ApiConfig.baseUrl);
});
