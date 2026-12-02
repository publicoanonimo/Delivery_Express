import 'solicitud_model.dart';
import 'cliente_model.dart';

class SolicitudesPaginadas {
  final int clienteId;
  final String clienteNombre;
  final String clienteEmail;
  final String clienteCodigo;
  final List<SolicitudModel> solicitudes;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final bool hasNextPage;
  final ClienteModel cliente;

  const SolicitudesPaginadas({
    required this.clienteId,
    required this.clienteNombre,
    required this.clienteEmail,
    required this.clienteCodigo,
    required this.solicitudes,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.hasNextPage,
    required this.cliente,
  });

  factory SolicitudesPaginadas.fromJson(Map<String, dynamic> json) {
    final cliente = Map<String, dynamic>.from(json['cliente'] as Map);
    final pagination = Map<String, dynamic>.from(json['solicitudes'] as Map);
    final data = (pagination['data'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              SolicitudModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    return SolicitudesPaginadas(
      clienteId: int.tryParse('${cliente['id']}') ?? 0,
      clienteNombre: cliente['name']?.toString() ?? '',
      clienteEmail: cliente['email']?.toString() ?? '',
      clienteCodigo: cliente['codigo_cliente']?.toString() ?? '',
      solicitudes: data,
      currentPage: int.tryParse('${pagination['current_page']}') ?? 1,
      lastPage: int.tryParse('${pagination['last_page']}') ?? 1,
      perPage: int.tryParse('${pagination['per_page']}') ?? 50,
      total: int.tryParse('${pagination['total']}') ?? data.length,
      hasNextPage: pagination['next_page_url'] != null,
      cliente: ClienteModel.fromJson(cliente),
    );
  }
}
