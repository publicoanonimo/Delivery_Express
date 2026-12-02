import '../models/solicitudes_admin_paginadas.dart';

abstract class AdminSolicitudesRepository {
  Future<SolicitudesAdminPaginadas> obtenerSolicitudes({
    int page = 1,
    int perPage = 20,
    String? estado,
  });
}
