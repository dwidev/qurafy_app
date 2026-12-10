import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/services/entitlement_notification_presenter.dart';
import 'package:qurafy_app/features/subscription/presentation/entitlement_push_controller.dart';

class _MockPresenter extends Mock implements EntitlementNotificationPresenter {}

void main() {
  late _MockPresenter presenter;

  setUpAll(() {
    registerFallbackValue('');
  });

  setUp(() {
    presenter = _MockPresenter();
    when(
      () => presenter.show(
        title: any(named: 'title'),
        body: any(named: 'body'),
        reason: any(named: 'reason'),
        eventId: any(named: 'eventId'),
      ),
    ).thenAnswer((_) async {});
  });

  EntitlementPushController controller(void Function() onRefresh) {
    return EntitlementPushController(
      refresh: () async => onRefresh(),
      presenter: presenter,
    );
  }

  test('dua pesan identik hanya menyegarkan sekali', () async {
    var refreshes = 0;
    final subject = controller(() => refreshes++);
    const message = RemoteMessage(
      data: {'type': 'entitlement', 'reason': 'renewal', 'eventId': 'evt-1'},
    );

    await subject.handleForeground(message, isAppInForeground: true);
    await subject.handleForeground(message, isAppInForeground: true);

    expect(refreshes, 1);
  });

  test('alasan berbeda tidak tertelan', () async {
    var refreshes = 0;
    final subject = controller(() => refreshes++);

    await subject.handleForeground(
      const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'renewal', 'eventId': 'evt-1'},
      ),
      isAppInForeground: true,
    );
    await subject.handleForeground(
      const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'grace', 'eventId': 'evt-2'},
      ),
      isAppInForeground: true,
    );

    expect(refreshes, 2);
  });

  test('grace di depan menampilkan teks dari server', () async {
    final subject = controller(() {});

    await subject.handleForeground(
      const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'grace', 'eventId': 'evt-9'},
        notification: RemoteNotification(
          title: 'Masa tenggang',
          body: 'Pembayaran gagal.',
        ),
      ),
      isAppInForeground: true,
    );

    verify(
      () => presenter.show(
        title: 'Masa tenggang',
        body: 'Pembayaran gagal.',
        reason: 'grace',
        eventId: 'evt-9',
      ),
    ).called(1);
  });

  test('peristiwa data-only tidak menampilkan notifikasi', () async {
    final subject = controller(() {});

    await subject.handleForeground(
      const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'renewal', 'eventId': 'evt-2'},
      ),
      isAppInForeground: true,
    );

    verifyNever(
      () => presenter.show(
        title: any(named: 'title'),
        body: any(named: 'body'),
        reason: any(named: 'reason'),
        eventId: any(named: 'eventId'),
      ),
    );
  });

  test('grace di latar tidak dirender ulang oleh aplikasi', () async {
    final subject = controller(() {});

    await subject.handleForeground(
      const RemoteMessage(
        data: {'type': 'entitlement', 'reason': 'grace', 'eventId': 'evt-3'},
        notification: RemoteNotification(title: 'Masa tenggang', body: 'Isi'),
      ),
      isAppInForeground: false,
    );

    verifyNever(
      () => presenter.show(
        title: any(named: 'title'),
        body: any(named: 'body'),
        reason: any(named: 'reason'),
        eventId: any(named: 'eventId'),
      ),
    );
  });
}
