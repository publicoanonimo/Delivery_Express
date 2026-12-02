import '../models/cliente_model.dart';
import '../models/resumen_solicitudes_model.dart';
import '../models/solicitud_model.dart';

abstract class ClienteRepository {
  Future<ClienteModel> obtenerDatosCliente(String clienteId);
  Future<ResumenSolicitudesModel> obtenerResumen(String clienteId);
  Future<List<SolicitudModel>> obtenerHistorial(String clienteId);
  Future<SolicitudModel> crearSolicitud(SolicitudModel solicitud);
  Future<ClienteModel> actualizarPerfilCliente(
    String clienteId, {
    required String name,
    required String numeroCarnet,
    required String telefono,
    required String direccion,
  });
}
