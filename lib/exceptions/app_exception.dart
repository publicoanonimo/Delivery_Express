enum ErrorType {
  connection,
  server,
  notFound,
  unauthorized,
  forbidden,
  validation,
  timeout,
  unknown,
}

sealed class AppException implements Exception {
  final String message;

  const AppException(this.message);

  ErrorType get type;

  @override
  String toString() => message;
}

class ConnectionException extends AppException {
  const ConnectionException([
    super.message =
        'No tienes conexión a internet. Verifica tu red e intenta de nuevo.',
  ]);

  @override
  ErrorType get type => ErrorType.connection;
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'Estamos teniendo problemas técnicos. Intenta más tarde.',
  ]);

  @override
  ErrorType get type => ErrorType.server;
}

class ServicioCorreoNoDisponibleException extends AppException {
  const ServicioCorreoNoDisponibleException([
    super.message =
        'El servicio de correo no está disponible en este momento, intenta más tarde',
  ]);

  @override
  ErrorType get type => ErrorType.server;
}

class NotFoundException extends AppException {
  const NotFoundException([
    super.message =
        'No encontramos ninguna solicitud con ese código. Verifica e intenta nuevamente.',
  ]);

  @override
  ErrorType get type => ErrorType.notFound;
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'La autorización no es válida. Inicia sesión nuevamente.',
  ]);

  @override
  ErrorType get type => ErrorType.unauthorized;
}

class ForbiddenException extends AppException {
  const ForbiddenException([
    super.message = 'No tienes permiso para realizar esta operación.',
  ]);

  @override
  ErrorType get type => ErrorType.forbidden;
}

class ValidationException extends AppException {
  const ValidationException(super.message);

  @override
  ErrorType get type => ErrorType.validation;
}

class GoogleAccountNotRegisteredException extends AppException {
  final String email;
  final String googleSub;

  const GoogleAccountNotRegisteredException(
    super.message, {
    required this.email,
    required this.googleSub,
  });

  @override
  ErrorType get type => ErrorType.validation;
}

class TimeoutException extends AppException {
  const TimeoutException([
    super.message = 'La solicitud tardó demasiado. Intenta de nuevo.',
  ]);

  @override
  ErrorType get type => ErrorType.timeout;
}

class UnknownException extends AppException {
  const UnknownException([
    super.message = 'Ocurrió un error inesperado. Intenta de nuevo.',
  ]);

  @override
  ErrorType get type => ErrorType.unknown;
}

AppException mapException(Object error) {
  if (error is AppException) return error;
  return UnknownException(error.toString());
}
