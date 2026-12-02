import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class FrequentRecipient {
  final String id;
  final String name;
  final String phone;
  final String deliveryAddress;

  const FrequentRecipient({
    required this.id,
    required this.name,
    required this.phone,
    required this.deliveryAddress,
  });

  factory FrequentRecipient.fromJson(Map<String, dynamic> json) {
    return FrequentRecipient(
      id: json['id']?.toString() ?? '',
      name: json['nombre']?.toString() ?? '',
      phone: json['telefono']?.toString() ?? '',
      deliveryAddress: json['direccion_entrega']?.toString() ?? '',
    );
  }

  Map<String, String> toJson() => {
    'id': id,
    'nombre': name,
    'telefono': phone,
    'direccion_entrega': deliveryAddress,
  };
}

class FrequentRecipientService {
  static const _storagePrefix = 'destinatarios_frecuentes_';

  Future<List<FrequentRecipient>> getFrequentRecipients(
    String clienteId,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getStringList('$_storagePrefix$clienteId') ?? [];
    final recipients = <FrequentRecipient>[];
    for (final value in raw) {
      try {
        final json = jsonDecode(value);
        if (json is Map<String, dynamic>) {
          recipients.add(FrequentRecipient.fromJson(json));
        }
      } on FormatException {
        // Ignora registros locales dañados y conserva los demás.
      }
    }
    recipients.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return recipients;
  }

  Future<void> saveFrequentRecipient({
    required String clienteId,
    required String name,
    required String phone,
    required String deliveryAddress,
  }) async {
    final normalizedName = name.trim().toLowerCase();
    final normalizedPhone = phone.trim();
    final normalizedAddress = deliveryAddress.trim().toLowerCase();
    final recipients = await getFrequentRecipients(clienteId);
    final duplicate = recipients.any(
      (recipient) =>
          recipient.name.trim().toLowerCase() == normalizedName &&
          recipient.phone.trim() == normalizedPhone &&
          recipient.deliveryAddress.trim().toLowerCase() == normalizedAddress,
    );
    if (duplicate) return;

    recipients.add(
      FrequentRecipient(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.trim(),
        phone: phone.trim(),
        deliveryAddress: deliveryAddress.trim(),
      ),
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      '$_storagePrefix$clienteId',
      recipients.map((recipient) => jsonEncode(recipient.toJson())).toList(),
    );
  }
}
