import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/services/entitlement_notification_presenter.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_push_listener.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ketukan entitlement membuka layar kelola langganan', () async {
    final presenter = EntitlementNotificationPresenter();
    final action = presenter.onAction.first;

    presenter.handleResponse(
      const NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        payload: '{"type":"entitlement","reason":"grace","eventId":"evt-1"}',
      ),
    );

    final result = await action;
    expect(result.reason, 'grace');
    expect(result.eventId, 'evt-1');
    expect(
      EntitlementPushListener.managePath,
      AppRouter.manageSubscriptionPath,
    );
  });

  test('ketukan pengingat tidak ditangani jalur entitlement', () async {
    final presenter = EntitlementNotificationPresenter();
    var actions = 0;
    final subscription = presenter.onAction.listen((_) => actions++);

    presenter.handleResponse(
      const NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        payload: '{"kind":"daily","reminderLogId":"log-1"}',
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(actions, 0);
    await subscription.cancel();
  });
}
