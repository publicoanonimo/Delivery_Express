import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

http.Client createApiClient({bool allowBadCertificate = false}) {
  final httpClient = HttpClient();
  if (allowBadCertificate &&
      const bool.fromEnvironment('dart.vm.product') == false) {
    httpClient.badCertificateCallback =
        (X509Certificate certificate, String host, int port) => true;
  }
  return IOClient(httpClient);
}
