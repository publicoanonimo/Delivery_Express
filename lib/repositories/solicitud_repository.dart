import '../models/solicitudes_paginadas.dart';
import '../models/solicitud_crear_request.dart';
import '../models/solicitud_model.dart';

abstract class SolicitudRepository {
  Future<SolicitudesPaginadas> obtenerSolicitudesCliente(
    String clienteId, {
    int page = 1,
    int perPage = 50,
  });

  Future<String> crearSolicitud(SolicitudCrearRequest request);
}

extension SolicitudRepositoryPagination on SolicitudRepository {
  Future<List<SolicitudModel>> obtenerTodasSolicitudesCliente(
    String clienteId, {
    SolicitudesPaginadas? primeraPagina,
  }) async {
    var page = primeraPagina ?? await obtenerSolicitudesCliente(clienteId);
    final solicitudes = [...page.solicitudes];

    while (page.hasNextPage && page.currentPage < page.lastPage) {
      final nextPage = await obtenerSolicitudesCliente(
        clienteId,
        page: page.currentPage + 1,
        perPage: page.perPage,
      );
      if (nextPage.currentPage <= page.currentPage) {
        throw StateError('La paginación de solicitudes no avanzó.');
      }
      solicitudes.addAll(nextPage.solicitudes);
      page = nextPage;
    }

    return solicitudes;
  }
}
