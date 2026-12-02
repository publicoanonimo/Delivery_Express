import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/solicitud_model.dart';
import 'package_status_diff.dart';

class PackageNotification {
  final String id;
  final String packageCode;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;

  const PackageNotification({
    required this.id,
    required this.packageCode,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
  });

  PackageNotification copyWith({bool? isRead}) => PackageNotification(
    id: id,
    packageCode: packageCode,
    title: title,
    message: message,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
  );

  factory PackageNotification.fromJson(Map<String, dynamic> json) {
    return PackageNotification(
      id: json['id']?.toString() ?? '',
      packageCode: json['packageCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isRead: json['isRead'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'packageCode': packageCode,
    'title': title,
    'message': message,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };
}

class NotificationService {
  // Las notificaciones de estado se generan localmente después de consultar
  // las solicitudes, tanto con la app abierta como desde WorkManager.
  static const _informativeChannelId = 'informativo';
  static const _actionChannelId = 'accion_requerida';
  static const _statePrefix = 'notification_states_v2_';
  static const _historyPrefix = 'package_notification_history_v1_';
  static const _historyLimit = 70;

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize({bool requestPermission = true}) async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: requestPermission,
      requestBadgePermission: requestPermission,
      requestSoundPermission: requestPermission,
    );
    final settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );
    await _notifications.initialize(settings);

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (requestPermission) {
      await android?.requestNotificationsPermission();
      final darwin = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await darwin?.requestPermissions(alert: true, badge: true, sound: true);
    }
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _actionChannelId,
        'Acción requerida',
        description: 'Avisos que requieren una acción del cliente.',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _informativeChannelId,
        'Informativo',
        description: 'Actualizaciones del estado de los envíos.',
        importance: Importance.defaultImportance,
        playSound: false,
        enableVibration: false,
      ),
    );
    _initialized = true;
  }

  Future<bool> areNotificationsEnabled() async {
    await initialize(requestPermission: false);
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.areNotificationsEnabled() ?? false;
  }

  Future<void> verificarCambios(
    String clienteId,
    List<SolicitudModel> solicitudes, {
    bool requestPermission = true,
  }) async {
    await initialize(requestPermission: requestPermission);
    final preferences = await SharedPreferences.getInstance();
    final key = '$_statePrefix$clienteId';
    final previousJson = preferences.getString(key);
    final previous = previousJson == null
        ? <String, String>{}
        : _decodeState(previousJson);
    final current = packageStatusSnapshot(solicitudes);
    for (final solicitud in changedPackageStatuses(previous, solicitudes)) {
      final message = _messageFor(
        SolicitudEstadoMapping.categoria(solicitud.estado),
        solicitud.codigoSolicitud.isNotEmpty
            ? solicitud.codigoSolicitud
            : 'Solicitud #${solicitud.id}',
      );
      await _saveHistoryEntry(preferences, clienteId, solicitud, message);
      await _showStatusNotification(solicitud);
    }

    await preferences.setString(key, jsonEncode(current));
  }

  Future<List<PackageNotification>> getHistory(String clienteId) async {
    final preferences = await SharedPreferences.getInstance();
    final key = '$_historyPrefix$clienteId';
    final history = _decodeHistory(preferences.getString(key));
    if (history.length <= _historyLimit) return history;

    final recentHistory = history.take(_historyLimit).toList();
    await preferences.setString(
      key,
      jsonEncode(recentHistory.map((item) => item.toJson()).toList()),
    );
    return recentHistory;
  }

  Future<void> markAllRead(String clienteId) async {
    final preferences = await SharedPreferences.getInstance();
    final key = '$_historyPrefix$clienteId';
    final history = _decodeHistory(preferences.getString(key));
    if (history.every((item) => item.isRead)) return;
    await preferences.setString(
      key,
      jsonEncode(
        history.map((item) => item.copyWith(isRead: true).toJson()).toList(),
      ),
    );
  }

  Future<void> markRead(String clienteId, String notificationId) async {
    final preferences = await SharedPreferences.getInstance();
    final key = '$_historyPrefix$clienteId';
    final history = _decodeHistory(preferences.getString(key));
    final index = history.indexWhere((item) => item.id == notificationId);
    if (index == -1 || history[index].isRead) return;
    history[index] = history[index].copyWith(isRead: true);
    await preferences.setString(
      key,
      jsonEncode(history.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> deleteNotification(
    String clienteId,
    String notificationId,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final key = '$_historyPrefix$clienteId';
    final history = _decodeHistory(preferences.getString(key));
    history.removeWhere((item) => item.id == notificationId);
    await preferences.setString(
      key,
      jsonEncode(history.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> clearHistory(String clienteId) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('$_historyPrefix$clienteId');
  }

  Future<void> _saveHistoryEntry(
    SharedPreferences preferences,
    String clienteId,
    SolicitudModel solicitud,
    (String, String) message,
  ) async {
    final key = '$_historyPrefix$clienteId';
    final history = _decodeHistory(preferences.getString(key));
    final now = DateTime.now();
    final packageCode = solicitud.codigoSolicitud.isNotEmpty
        ? solicitud.codigoSolicitud
        : 'Solicitud #${solicitud.id}';
    history.insert(
      0,
      PackageNotification(
        id: '${packageStatusKey(solicitud)}-${now.microsecondsSinceEpoch}',
        packageCode: packageCode,
        title: message.$1,
        message: message.$2,
        createdAt: now,
      ),
    );
    if (history.length > _historyLimit) {
      history.removeRange(_historyLimit, history.length);
    }
    await preferences.setString(
      key,
      jsonEncode(history.map((item) => item.toJson()).toList()),
    );
  }

  List<PackageNotification> _decodeHistory(String? value) {
    if (value == null || value.isEmpty) return [];
    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map(
            (item) =>
                PackageNotification.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on FormatException {
      return [];
    }
  }

  Future<void> _showStatusNotification(SolicitudModel solicitud) async {
    final estado = SolicitudEstadoMapping.categoria(solicitud.estado);
    final codigo = solicitud.codigoSolicitud.isNotEmpty
        ? solicitud.codigoSolicitud
        : 'Solicitud #${solicitud.id}';
    final message = _messageFor(estado, codigo);
    final isActionRequired =
        estado == EstadoSolicitud.cartero ||
        estado == EstadoSolicitud.ventanilla;
    final channelId = isActionRequired
        ? _actionChannelId
        : _informativeChannelId;
    final details = AndroidNotificationDetails(
      channelId,
      isActionRequired ? 'Acción requerida' : 'Informativo',
      channelDescription: isActionRequired
          ? 'Avisos que requieren una acción del cliente.'
          : 'Actualizaciones del estado de los envíos.',
      importance: isActionRequired
          ? Importance.high
          : Importance.defaultImportance,
      priority: isActionRequired ? Priority.high : Priority.defaultPriority,
      playSound: isActionRequired,
      enableVibration: isActionRequired,
    );

    await _notifications.show(
      _notificationId(solicitud),
      message.$1,
      message.$2,
      NotificationDetails(android: details),
    );
  }

  Map<String, String> _decodeState(String value) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) {
        return decoded.map<String, String>(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      }
    } on FormatException {
      // Un estado corrupto se reemplaza con el estado actual.
    }
    return <String, String>{};
  }

  int _notificationId(SolicitudModel solicitud) {
    final value = packageStatusKey(solicitud);
    var hash = 2166136261;
    for (final unit in value.codeUnits) {
      hash = (hash ^ unit) * 16777619;
      hash &= 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  (String, String) _messageFor(EstadoSolicitud estado, String codigo) {
    switch (estado) {
      case EstadoSolicitud.solicitudEnviada:
        return (
          'Solicitud recibida',
          'Tu solicitud $codigo fue registrada y está siendo procesada',
        );
      case EstadoSolicitud.almacen:
        return (
          'Tu paquete está en almacén',
          '$codigo llegó a nuestro almacén de origen',
        );
      case EstadoSolicitud.transito:
        return (
          'Tu paquete está en camino',
          '$codigo va en tránsito hacia su destino',
        );
      case EstadoSolicitud.recibido:
        return (
          'Tu paquete llegó a destino',
          '$codigo fue recibido en la ciudad destino',
        );
      case EstadoSolicitud.entregado:
        return (
          'Tu paquete fue entregado',
          '$codigo fue entregado al destinatario',
        );
      case EstadoSolicitud.cartero:
        return (
          '⚠️ Un cartero está en camino',
          '$codigo será entregado por un cartero. Mantente atento',
        );
      case EstadoSolicitud.ventanilla:
        return (
          '⚠️ Debes recoger tu paquete',
          '$codigo te espera en ventanilla para su recojo',
        );
      case EstadoSolicitud.devolucion:
        return (
          'Tu paquete fue devuelto',
          '$codigo entró en proceso de devolución',
        );
      case EstadoSolicitud.cancelado:
        return ('Solicitud cancelada', '$codigo fue cancelada');
      case EstadoSolicitud.desconocido:
        return ('Actualización de tu envío', '$codigo cambió de estado');
    }
  }
}
