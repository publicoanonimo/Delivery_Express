class RegistroRequest {
  final String name;
  final String email;
  final String password;
  final String passwordConfirmation;
  final String deviceName;
  final String numeroCarnet;
  final String telefono;
  final String direccion;

  const RegistroRequest({
    required this.name,
    required this.email,
    required this.password,
    required this.passwordConfirmation,
    this.deviceName = 'Delivery Express',
    required this.numeroCarnet,
    required this.telefono,
    required this.direccion,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'password': password,
    'password_confirmation': passwordConfirmation,
    'device_name': deviceName,
    'numero_carnet': numeroCarnet,
    'telefono': telefono,
    'direccion': direccion,
    'tipodocumentoidentidad': null,
  };
}
