/// Claves centralizadas que usan los servicios de almacenamiento local.
abstract final class StorageKeys {
  static const isLoggedIn = 'is_logged_in';
  static const clienteId = 'cliente_id';
  static const token = 'token';
  static const nombreCliente = 'nombre_cliente';
  static const correoCliente = 'correo_cliente';
  static const clientePerfil = 'cliente_perfil';
  static const cachedHistorialPrefix = 'cached_historial_';
  static const ultimaActualizacionHistorialPrefix =
      'ultima_actualizacion_historial_';

  static String cachedHistorial(String clienteId) =>
      '$cachedHistorialPrefix$clienteId';

  static String ultimaActualizacionHistorial(String clienteId) =>
      '$ultimaActualizacionHistorialPrefix$clienteId';
}
