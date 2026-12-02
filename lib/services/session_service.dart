import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cliente_model.dart';
import '../storage/storage_keys.dart';

const _clienteIdPorEmailKey = 'cliente_id_por_email';

class LocalSession {
  final String clienteId;
  final String token;
  final String nombreCliente;
  final String correoCliente;
  final ClienteModel? cliente;

  const LocalSession({
    required this.clienteId,
    required this.token,
    required this.nombreCliente,
    required this.correoCliente,
    this.cliente,
  });
}

/// Guarda únicamente los datos necesarios para restaurar la sesión local.
class SessionService {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  Future<String?> obtenerClienteId() async {
    final session = await readSession();
    return session?.clienteId;
  }

  Future<void> saveSession({
    required String clienteId,
    String? token,
    required String nombreCliente,
    String correoCliente = '',
    ClienteModel? cliente,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(StorageKeys.isLoggedIn, true);
    await preferences.setString(StorageKeys.clienteId, clienteId);
    await preferences.setString(StorageKeys.nombreCliente, nombreCliente);
    await preferences.setString(StorageKeys.correoCliente, correoCliente);
    if (cliente != null) {
      await preferences.setString(
        StorageKeys.clientePerfil,
        jsonEncode(cliente.toJson()),
      );
    }

    final safeToken = (token ?? '').trim();
    if (safeToken.isNotEmpty) {
      await _secureStorage.write(key: StorageKeys.token, value: safeToken);
    } else {
      await _secureStorage.delete(key: StorageKeys.token);
    }

    if (correoCliente.trim().isNotEmpty) {
      await guardarClienteIdPorEmail(correoCliente, clienteId);
    }
  }

  Future<Map<String, String>> obtenerMapaClienteIdPorEmail() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_clienteIdPorEmailKey);
    if (raw == null || raw.trim().isEmpty) return {};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map<String, String>(
        (key, value) => MapEntry(key.toString(), value.toString()),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> guardarClienteIdPorEmail(String email, String clienteId) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || clienteId.trim().isEmpty) return;

    final preferences = await SharedPreferences.getInstance();
    final existing = await obtenerMapaClienteIdPorEmail();
    existing[normalizedEmail] = clienteId.trim();
    await preferences.setString(_clienteIdPorEmailKey, jsonEncode(existing));
  }

  Future<String?> obtenerClienteIdPorEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty) return null;
    final map = await obtenerMapaClienteIdPorEmail();
    return map[normalizedEmail];
  }

  Future<LocalSession?> readSession() async {
    final preferences = await SharedPreferences.getInstance();
    final isLoggedIn = preferences.getBool(StorageKeys.isLoggedIn) ?? false;
    final clienteId = preferences.getString(StorageKeys.clienteId);

    if (!isLoggedIn || clienteId == null || clienteId.isEmpty) return null;

    final legacyToken = preferences.getString(StorageKeys.token);
    final secureToken = await _secureStorage.read(key: StorageKeys.token);
    final token = secureToken ?? legacyToken ?? '';

    if (token.isNotEmpty && legacyToken != null && legacyToken.isNotEmpty) {
      await _secureStorage.write(key: StorageKeys.token, value: token);
      await preferences.remove(StorageKeys.token);
    }

    return LocalSession(
      clienteId: clienteId,
      token: token,
      nombreCliente:
          preferences.getString(StorageKeys.nombreCliente) ?? 'Cliente',
      correoCliente: preferences.getString(StorageKeys.correoCliente) ?? '',
      cliente: preferences.getString(StorageKeys.clientePerfil) == null
          ? null
          : ClienteModel.fromJson(
              Map<String, dynamic>.from(
                jsonDecode(preferences.getString(StorageKeys.clientePerfil)!)
                    as Map,
              ),
            ),
    );
  }

  Future<void> clearSession() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(StorageKeys.isLoggedIn);
    await preferences.remove(StorageKeys.clienteId);
    await preferences.remove(StorageKeys.token);
    await preferences.remove(StorageKeys.nombreCliente);
    await preferences.remove(StorageKeys.correoCliente);
    await preferences.remove(StorageKeys.clientePerfil);
    await _secureStorage.delete(key: StorageKeys.token);
  }

  Future<void> sesionExpirada() async {
    await clearSession();
  }
}
