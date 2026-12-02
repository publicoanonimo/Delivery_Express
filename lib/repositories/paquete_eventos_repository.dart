import '../models/paquete_evento_model.dart';

abstract class PaqueteEventosRepository {
  Future<List<PaqueteEventoModel>> obtenerEventos();
}
