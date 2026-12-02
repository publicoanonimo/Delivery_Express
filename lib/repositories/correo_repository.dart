abstract class CorreoRepository {
  Future<void> enviarCorreo({
    required List<String> para,
    required String asunto,
    required String mensaje,
  });
}
