import 'package:http/http.dart' as http;

http.Client createApiClient({bool allowBadCertificate = false}) =>
    http.Client();
