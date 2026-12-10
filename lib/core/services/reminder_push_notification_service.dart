import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

import '../../features/reminders/domain/entities/reminder_push_payload.dart';
import '../extensions/remote_message_extension.dart';
import 'base_push_notification_service.dart';

/// Service push khusus untuk domain pengingat rencana khatam.
@lazySingleton
class ReminderPushNotificationService extends BasePushNotificationService {
  /// Notifikasi pengingat diketuk saat aplikasi sedang berjalan.
  Stream<ReminderPushPayload> get onReminderOpened => FirebaseMessaging
      .onMessageOpenedApp
      .where((message) => message.isReminder)
      .map((message) => ReminderPushPayload.fromData(message.data));

  /// Notifikasi pengingat yang membuka aplikasi dari keadaan mati (terminated).
  Future<ReminderPushPayload?> getInitialReminderMessage() {
    return getInitialPayload(
      (data) => ReminderPushPayload.fromData(data),
      accept: (data) => !isSystemNotification(data) && !isEntitlement(data),
    );
  }
}
