import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../repositories/solicitud_repository.dart';
import '../repositories/solicitud_repository_api.dart';
import 'auth_provider.dart';

final solicitudRepositoryProvider = Provider<SolicitudRepository>((ref) {
  final token = ref.watch(authProvider.select((state) => state.token));
  return SolicitudRepositoryApi(
    baseUrl: ApiConfig.baseUrl,
    authorizationToken: token,
  );
});
