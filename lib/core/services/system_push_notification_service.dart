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
          .where((message) => message.isSystemNotification)
          .map((message) => NotificationPushPayload.fromData(message.data));

  /// Notifikasi sistem yang membuka aplikasi dari keadaan mati (terminated).
  Future<NotificationPushPayload?> getInitialSystemNotification() {
    return getInitialPayload(
      (data) => NotificationPushPayload.fromData(data),
      accept: isSystemNotification,
    );
  }
}
