import '../models/user_model.dart';
import '../models/cliente_model.dart';
import '../models/registro_request.dart';

class AuthResult {
  final AuthUser user;
  final String token;
  final ClienteModel? cliente;

  const AuthResult({required this.user, this.token = '', this.cliente});
}

abstract class AuthRepository {
  Future<AuthResult> login(String email, String password);
  Future<AuthResult> loginConGoogle(String idToken, {String? email});
  Future<AuthResult> registrar(RegistroRequest request);
  Future<void> actualizarPassword(
    String clienteId, {
    required String password,
    required String passwordConfirmation,
  });
  Future<void> logout();
  Future<bool> verificarSesionActiva();
}
