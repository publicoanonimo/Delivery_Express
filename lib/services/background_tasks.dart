import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:workmanager/workmanager.dart';

import '../config/api_config.dart';
import '../repositories/solicitud_repository_api.dart';
import 'notification_service.dart';
import 'session_service.dart';

const packageStatusTaskName = 'verificarEstadoPaquetes';
const packageStatusUniqueName = 'verificar-estado-paquetes';

bool _workmanagerInitialized = false;

bool get _isSupportedPlatform =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != packageStatusTaskName) return true;

    try {
      await dotenv.load(isOptional: true);
      final session = await SessionService().readSession();
      if (session == null ||
          session.clienteId.isEmpty ||
          session.token.isEmpty) {
        return true;
      }

      final repository = SolicitudRepositoryApi(
        baseUrl: ApiConfig.baseUrl,
        authorizationToken: session.token,
      );
      final page = await repository.obtenerSolicitudesCliente(
        session.clienteId,
      );
      await NotificationService().verificarCambios(
        session.clienteId,
        page.solicitudes,
        requestPermission: false,
      );
      return true;
    } catch (_) {
      return false;
    }
  });
}

Future<void> initializeBackgroundTasks() async {
  if (!_isSupportedPlatform || _workmanagerInitialized) return;

  await Workmanager().initialize(callbackDispatcher);
  _workmanagerInitialized = true;
}

Future<void> registerPackageStatusTask() async {
  if (!_isSupportedPlatform) return;
  await initializeBackgroundTasks();
  await Workmanager().registerPeriodicTask(
    packageStatusUniqueName,
    packageStatusTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 15),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}

Future<void> cancelBackgroundTasks() async {
  if (!_isSupportedPlatform) return;
  await Workmanager().cancelAll();
}

// LIMITACIÓN: Android puede retrasar la ejecución de esta tarea si el dispositivo está en modo ahorro de batería o Doze mode - los 15 minutos son un mínimo garantizado por el sistema, no una ejecución exacta puntual. En iOS, el background fetch es controlado enteramente por el sistema operativo y NO garantiza intervalos fijos - esta solución es confiable principalmente en Android.
