import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

import '../../features/notification/domain/entities/notification_push_payload.dart';
import '../extensions/remote_message_extension.dart';
import 'base_push_notification_service.dart';

/// Service push khusus untuk domain notifikasi sistem (mutiara ayat dan pencapaian).
@lazySingleton
class SystemPushNotificationService extends BasePushNotificationService {
  /// Notifikasi sistem diketuk saat aplikasi sedang berjalan.
  Stream<NotificationPushPayload> get onSystemNotificationOpened =>
      FirebaseMessaging.onMessageOpenedApp
          .where(
            (message) => message.isSystemNotification || message.isHaidPause,
          )
          .map((message) => NotificationPushPayload.fromData(message.data));

  /// Notifikasi sistem atau Haid Pause yang membuka aplikasi dari keadaan mati.
  Future<NotificationPushPayload?> getInitialSystemNotification() {
    return getInitialPayload(
      (data) => NotificationPushPayload.fromData(data),
      accept: (data) =>
          isSystemNotification(data) ||
          data['type'] == 'haid_pause' ||
          data['deepLink'] == NotificationPushPayload.haidPauseDeepLink,
    );
  }
}
