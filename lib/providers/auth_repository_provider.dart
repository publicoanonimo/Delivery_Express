import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../repositories/auth_repository.dart';
import '../repositories/auth_repository_api.dart';
import 'local_storage_providers.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryApi(
    baseUrl: ApiConfig.baseUrl,
    sessionService: ref.read(sessionServiceProvider),
  );
});
