import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/services/reminder_push_notification_service.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

class _TestReminderService extends ReminderPushNotificationService {
  _TestReminderService(this._messaging);

  final FirebaseMessaging _messaging;

  @override
  FirebaseMessaging get messaging => _messaging;

  @override
  Future<void> initialize() async {}
}

void main() {
  test('pesan pembuka entitlement tidak masuk jalur pengingat', () async {
    final messaging = _MockMessaging();
    when(() => messaging.getInitialMessage()).thenAnswer(
      (_) async => const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'grace', 'eventId': 'evt-1'},
      ),
    );

    final payload = await _TestReminderService(messaging)
        .getInitialReminderMessage();

    expect(payload, isNull);
  });

  test('pesan pembuka pengingat tetap masuk jalur pengingat', () async {
    final messaging = _MockMessaging();
    when(() => messaging.getInitialMessage()).thenAnswer(
      (_) async => const RemoteMessage(
        data: {'kind': 'daily', 'reminderLogId': 'log-1'},
      ),
    );

    final payload = await _TestReminderService(messaging)
        .getInitialReminderMessage();

    expect(payload?.reminderLogId, 'log-1');
  });
}
