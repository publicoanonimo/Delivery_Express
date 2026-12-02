import 'package:flutter_riverpod/flutter_riverpod.dart';

class RegistroFlowData {
  final String email;
  final String password;
  final String passwordConfirmation;

  const RegistroFlowData({
    required this.email,
    required this.password,
    required this.passwordConfirmation,
  });
}

class RegistroFlowNotifier extends StateNotifier<RegistroFlowData?> {
  RegistroFlowNotifier() : super(null);

  void guardarCredenciales({
    required String email,
    required String password,
    required String passwordConfirmation,
  }) {
    state = RegistroFlowData(
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }

  void limpiar() => state = null;
}

final registroFlowProvider =
    StateNotifierProvider<RegistroFlowNotifier, RegistroFlowData?>(
      (ref) => RegistroFlowNotifier(),
    );
