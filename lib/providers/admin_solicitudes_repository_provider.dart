import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../repositories/admin_solicitudes_repository.dart';
import '../repositories/admin_solicitudes_repository_api.dart';

final adminSolicitudesRepositoryProvider = Provider<AdminSolicitudesRepository>(
  (ref) {
    return AdminSolicitudesRepositoryApi(baseUrl: ApiConfig.baseUrl);
  },
);
