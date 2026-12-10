import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/extensions/remote_message_extension.dart';

void main() {
  group('RemoteMessageX entitlement', () {
    test('peristiwa entitlement bukan pengingat dan bukan sistem', () {
      const message = RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'grace', 'eventId': 'evt-1'},
      );

      expect(message.isEntitlement, isTrue);
      expect(message.isReminder, isFalse);
      expect(message.isSystemNotification, isFalse);
      expect(message.entitlementReason, 'grace');
      expect(message.entitlementEventId, 'evt-1');
    });

    test('pengingat tetap pengingat, bukan entitlement', () {
      const message = RemoteMessage(
        data: {'kind': 'daily', 'reminderLogId': 'log-1'},
      );

      expect(message.isReminder, isTrue);
      expect(message.isEntitlement, isFalse);
    });

    test('pemberitahuan sistem tetap sistem, bukan pengingat', () {
      const message = RemoteMessage(
        data: {'category': 'hikmah', 'notificationId': 'notif-1'},
      );

      expect(message.isSystemNotification, isTrue);
      expect(message.isReminder, isFalse);
      expect(message.isEntitlement, isFalse);
    });
  });
}
