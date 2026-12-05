import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/services/base_push_notification_service.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

class _RecordingPushService extends BasePushNotificationService {
  _RecordingPushService(this._messaging);

  final FirebaseMessaging _messaging;
  final Completer<void> initialized = Completer<void>();
  final List<String> calls = [];

  @override
  FirebaseMessaging get messaging => _messaging;

  @override
  Future<void> initialize() async {
    calls.add('initialize');
    await initialized.future;
    calls.add('initialized');
  }
}

void main() {
  test('initial payload is read only after the service initialized', () async {
    final messaging = _MockMessaging();
    when(() => messaging.getInitialMessage()).thenAnswer(
      (_) async => const RemoteMessage(data: {'reminderLogId': 'log-1'}),
    );
    final service = _RecordingPushService(messaging);

    final payload = service.getInitialPayload(
      (data) => data['reminderLogId'] as String,
      accept: (_) => true,
    );

    await Future<void>.delayed(Duration.zero);
    expect(service.calls, ['initialize']);
    verifyNever(messaging.getInitialMessage);

    service.initialized.complete();
    expect(await payload, 'log-1');
    expect(service.calls, ['initialize', 'initialized']);
    verify(messaging.getInitialMessage).called(1);
  });
}
