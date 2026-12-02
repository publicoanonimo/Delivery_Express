import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/frequent_recipient_service.dart';
import '../services/notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationHistoryProvider =
    FutureProvider.family<List<PackageNotification>, String>((ref, clienteId) {
      return ref.read(notificationServiceProvider).getHistory(clienteId);
    });

final frequentRecipientServiceProvider = Provider<FrequentRecipientService>((
  ref,
) {
  return FrequentRecipientService();
});
