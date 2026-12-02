class ClienteModel {
  final String nombreCompleto;
  final String correo;
  final String telefono;
  final String ci;
  final String ciudad;
  final String direccion;
  final bool perfilCompleto;
  final String? tipoDocumentoIdentidad;
  final String? numeroCarnet;
  final String? razonSocial;

  const ClienteModel({
    required this.nombreCompleto,
    required this.correo,
    required this.telefono,
    required this.ci,
    required this.ciudad,
    required this.direccion,
    this.perfilCompleto = false,
    this.tipoDocumentoIdentidad,
    this.numeroCarnet,
    this.razonSocial,
  });

  factory ClienteModel.fromJson(Map<String, dynamic> json) {
    final numeroCarnet =
        json['numero_carnet']?.toString() ?? json['ci']?.toString() ?? '';
    return ClienteModel(
      nombreCompleto:
          json['nombreCompleto']?.toString() ??
          json['name']?.toString() ??
          'Cliente Desconocido',
      correo: json['correo']?.toString() ?? json['email']?.toString() ?? '',
      telefono:
          json['telefono']?.toString() ??
          json['telefono_contacto']?.toString() ??
          '',
      ci: numeroCarnet,
      ciudad: json['ciudad'] as String? ?? '',
      direccion:
          json['direccion']?.toString() ??
          json['direccion_entrega']?.toString() ??
          json['address']?.toString() ??
          '',
      perfilCompleto: json['perfil_completo'] as bool? ?? false,
      tipoDocumentoIdentidad: json['tipodocumentoidentidad']?.toString(),
      numeroCarnet: numeroCarnet.isEmpty ? null : numeroCarnet,
      razonSocial: json['razon_social']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': nombreCompleto,
      'numero_carnet': numeroCarnet,
      'telefono': telefono,
      'direccion': direccion,
      'nombreCompleto': nombreCompleto,
      'correo': correo,
      'ci': ci,
      'ciudad': ciudad,
      'perfil_completo': perfilCompleto,
      'tipodocumentoidentidad': tipoDocumentoIdentidad,
      'razon_social': razonSocial,
    };
  }
}
