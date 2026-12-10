import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../../core/extensions/remote_message_extension.dart';
import '../../../../core/services/entitlement_event_gate.dart';
import '../../../../core/services/entitlement_notification_presenter.dart';

/// Menjalankan satu peristiwa entitlement yang tiba saat aplikasi di depan.
///
/// Dipisah dari widget supaya aturan dedupe dan "hanya grace yang tampil"
/// bisa diuji tanpa FCM sungguhan. Penyegaran status tetap lewat
/// `EntitlementCubit.refreshNow` milik pemanggil.
class EntitlementPushController {
  final Future<void> Function() refresh;
  final EntitlementNotificationPresenter? presenter;
  final EntitlementEventGate _gate;

  EntitlementPushController({
    required this.refresh,
    this.presenter,
    EntitlementEventGate? gate,
  }) : _gate = gate ?? EntitlementEventGate();

  Future<void> handleForeground(
    RemoteMessage message, {
    required bool isAppInForeground,
  }) async {
    if (!message.isEntitlement) return;

    final handled = _gate.shouldHandle(
      reason: message.entitlementReason,
      eventId: message.entitlementEventId,
    );
    if (!handled) return;

    await refresh();

    // Pesan yang tiba di latar sudah ditampilkan sistem operasi.
    final notification = message.notification;
    final title = notification?.title;
    final body = notification?.body;
    if (!isAppInForeground || title == null || body == null) return;

    await presenter?.show(
      title: title,
      body: body,
      reason: message.entitlementReason,
      eventId: message.entitlementEventId,
    );
  }
}
