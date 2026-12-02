String? validateRequired(String? value, {required String fieldName}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    return '$fieldName es obligatorio';
  }
  return null;
}

String normalizePersonName(String value) {
  final words = value.trim().replaceAll(RegExp(r'\s+'), ' ').split(' ');
  return words
      .where((word) => word.isNotEmpty)
      .map((word) {
        final lower = word.toLowerCase();
        return lower[0].toUpperCase() + lower.substring(1);
      })
      .join(' ');
}

String? validateNombreCompleto(String? value) {
  final text = value?.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
  if (text.isEmpty) return 'El nombre es obligatorio';

  final words = text.split(' ');
  if (words.length > 5) {
    return 'Ingresa hasta 3 nombres y 2 apellidos como máximo';
  }

  if (!RegExp(
    r"^[a-zA-ZÀ-ÿ]+(?:['-][a-zA-ZÀ-ÿ]+)?(?: [a-zA-ZÀ-ÿ]+(?:['-][a-zA-ZÀ-ÿ]+)?){0,4}$",
  ).hasMatch(text)) {
    return 'El nombre solo puede contener letras';
  }

  return null;
}

String? validateCantidad(String? value) {
  final cantidad = int.tryParse(value?.trim() ?? '');
  if (cantidad == null || cantidad < 1) {
    return 'La cantidad debe ser un entero mayor o igual a 1';
  }
  if (cantidad > 5) {
    return 'La cantidad máxima es de 5 paquetes';
  }
  return null;
}

String? validateCarnet(String? value) {
  final text = value?.trim() ?? '';
  if (!RegExp(r'^\d{5,8}$').hasMatch(text)) {
    return 'El carnet debe tener entre 5 y 8 dígitos';
  }
  return null;
}

String? validateDireccion(String? value, {required String fieldName}) {
  return validateTextoRango(
    value,
    fieldName: fieldName,
    minLength: 5,
    maxLength: 200,
  );
}

String? validateTextoRango(
  String? value, {
  required String fieldName,
  required int minLength,
  required int maxLength,
}) {
  final text = value?.trim() ?? '';

  if (text.isEmpty) {
    return '$fieldName es obligatorio';
  }

  if (text.length < minLength) {
    return '$fieldName debe tener al menos $minLength caracteres';
  }

  if (text.length > maxLength) {
    return '$fieldName no puede exceder $maxLength caracteres';
  }

  return null;
}

String? validateOrigenDestino(String? value, {required String fieldName}) {
  final text = value?.trim() ?? '';

  if (text.isEmpty) {
    return '$fieldName es obligatorio';
  }

  if (text.length < 4 || text.length > 15) {
    return '$fieldName debe tener entre 4 y 15 caracteres';
  }

  return null;
}

String _normalizeText(String value) {
  return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}

String? validateOrigenDestinoNoIgual(
  String? origen, {
  required String destino,
}) {
  final origenNormalized = _normalizeText(origen ?? '');
  final destinoNormalized = _normalizeText(destino);

  if (origenNormalized.isEmpty || destinoNormalized.isEmpty) {
    return null;
  }

  if (origenNormalized == destinoNormalized) {
    return 'El destino no puede ser igual al origen';
  }

  return null;
}

String? validatePeso(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'El peso es obligatorio';
  }

  final normalized = value.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(normalized)) {
    return 'El peso debe ser un número válido, por ejemplo 2.5';
  }

  if (normalized.replaceAll('.', '').length > 3) {
    return 'El peso no puede tener más de 3 dígitos';
  }

  final peso = double.tryParse(normalized);
  if (peso == null) {
    return 'El peso debe ser un número válido';
  }

  if (peso <= 0) {
    return 'El peso debe ser mayor a 0 kg';
  }

  if (peso > 50) {
    return 'Para paquetes de más de 50 kg, contacta atención al cliente';
  }

  return null;
}

String? validateDescripcionPaquete(String? value) {
  final text = value?.trim() ?? '';

  if (text.isEmpty) {
    return 'La descripción del paquete es obligatoria';
  }

  if (text.length < 10) {
    return 'La descripción debe tener al menos 10 caracteres';
  }

  if (text.length > 500) {
    return 'La descripción no puede exceder 500 caracteres';
  }

  return null;
}

String? validateNombreDestinatario(String? value) {
  final text = value?.trim() ?? '';

  if (text.isEmpty) {
    return 'El nombre del destinatario es obligatorio';
  }

  if (text.length < 5 || text.length > 100) {
    return 'El nombre debe tener entre 5 y 100 caracteres';
  }

  if (!RegExp(r'^[a-zA-ZÀ-ÿ\s]+$').hasMatch(text)) {
    return 'El nombre solo puede contener letras y espacios';
  }

  return null;
}

String? validateTelefonoBoliviano(String? value) {
  final text = (value ?? '').trim();

  if (text.isEmpty) {
    return 'El teléfono es obligatorio';
  }

  if (!RegExp(r'^[6-7]\d{7}$').hasMatch(text)) {
    return 'El teléfono debe empezar con 6 o 7 y tener 8 dígitos';
  }

  return null;
}

String? validateEmail(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    return 'El correo es obligatorio';
  }

  if (text.length > 254 || text.contains(RegExp(r'\s'))) {
    return 'Ingresa un correo válido';
  }

  final parts = text.split('@');
  if (parts.length != 2) {
    return 'Ingresa un correo válido';
  }

  final localPart = parts[0];
  final domain = parts[1];
  final emailRegex = RegExp(r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+$");
  final domainRegex = RegExp(
    r'^(?=.{1,253}$)(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,63}$',
  );

  if (!emailRegex.hasMatch(localPart) ||
      localPart.startsWith('.') ||
      localPart.endsWith('.') ||
      localPart.contains('..') ||
      !domainRegex.hasMatch(domain)) {
    return 'Ingresa un correo válido';
  }

  return null;
}

String? validateConfirmPassword(String? value, String password) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    return 'Confirma tu contraseña';
  }
  if (text != password) {
    return 'Las contraseñas no coinciden';
  }
  return null;
}

String? validatePassword(String? value) {
  final text = value ?? '';
  if (text.trim().isEmpty) {
    return 'La contraseña es obligatoria';
  }
  if (text.length < 8) {
    return 'Debe tener al menos 8 caracteres';
  }
  if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(text)) {
    return 'La contraseña solo puede contener letras y números';
  }
  if (!RegExp(r'[A-Z]').hasMatch(text)) {
    return 'Debe incluir al menos una letra mayúscula';
  }
  if (!RegExp(r'[a-z]').hasMatch(text)) {
    return 'Debe incluir al menos una letra minúscula';
  }
  if (!RegExp(r'\d').hasMatch(text)) {
    return 'Debe incluir al menos un número';
  }
  return null;
}

String normalizeTelefonoBoliviano(String value) {
  final text = value.trim();
  final withoutSpaces = text.replaceAll(RegExp(r'\s+'), '').replaceAll('-', '');
  final normalized = withoutSpaces.startsWith('+')
      ? withoutSpaces.substring(1)
      : withoutSpaces;

  if (normalized.startsWith('591')) {
    return '+$normalized';
  }

  return '+591$normalized';
}

String telefonoNacionalBoliviano(String value) {
  final normalized = value
      .trim()
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('-', '');
  if (normalized.startsWith('+591')) return normalized.substring(4);
  if (normalized.startsWith('591')) return normalized.substring(3);
  return normalized;
}

double parsePesoNumerico(String value) {
  final normalized = value.trim().replaceAll(',', '.');
  return double.parse(normalized);
}
