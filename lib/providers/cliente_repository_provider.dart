import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_config.dart';
import '../repositories/cliente_repository.dart';
import '../repositories/cliente_repository_api.dart';

final clienteRepositoryProvider = Provider<ClienteRepository>((ref) {
  return ClienteRepositoryApi(baseUrl: ApiConfig.baseUrl);
});
