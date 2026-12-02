class ResumenSolicitudesModel {
  final int activas;
  final int pendientes;
  final int enTransito;
  final int enReparto;
  final int entregadas;
  final int canceladas;
  final int otros;
  final int eficiencia;

  const ResumenSolicitudesModel({
    required this.activas,
    required this.pendientes,
    required this.enTransito,
    this.enReparto = 0,
    required this.entregadas,
    required this.canceladas,
    this.otros = 0,
    required this.eficiencia,
  });

  factory ResumenSolicitudesModel.fromJson(Map<String, dynamic> json) {
    return ResumenSolicitudesModel(
      activas: json['activas'] as int? ?? 0,
      pendientes: json['pendientes'] as int? ?? 0,
      enTransito: json['enTransito'] as int? ?? 0,
      enReparto: json['enReparto'] as int? ?? 0,
      entregadas: json['entregadas'] as int? ?? 0,
      canceladas: json['canceladas'] as int? ?? 0,
      otros: json['otros'] as int? ?? 0,
      eficiencia: json['eficiencia'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activas': activas,
      'pendientes': pendientes,
      'enTransito': enTransito,
      'enReparto': enReparto,
      'entregadas': entregadas,
      'canceladas': canceladas,
      'otros': otros,
      'eficiencia': eficiencia,
    };
  }
}
