import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import 'base_notification_presenter.dart';

/// Ketukan pada kabar langganan: membuka layar kelola langganan.
class EntitlementNotificationAction {
  final String? reason;
  final String? eventId;

  const EntitlementNotificationAction({this.reason, this.eventId});
}

/// Presenter kabar langganan (masa tenggang dan sejenisnya).
///
/// Teksnya datang dari server dan ditampilkan apa adanya; aplikasi hanya
/// menyediakan kanal Android dan tujuan ketukan.
@lazySingleton
class EntitlementNotificationPresenter extends BaseNotificationPresenter {
  final _actionController =
      StreamController<EntitlementNotificationAction>.broadcast();

  EntitlementNotificationPresenter() {
    BaseNotificationPresenter.globalResponses.listen(handleResponse);
  }

  Stream<EntitlementNotificationAction> get onAction =>
      _actionController.stream;

  @override
  PushChannelConfig get channelConfig => PushChannelConfig.subscription;

  Future<void> show({
    required String title,
    required String body,
    String? reason,
    String? eventId,
  }) {
    return showNotification(
      id: _notificationIdFor(eventId),
      title: title,
      body: body,
      payload: {'type': 'entitlement', 'reason': reason, 'eventId': eventId},
    );
  }

  Future<void> dismiss({String? eventId}) {
    return cancelNotification(_notificationIdFor(eventId));
  }

  @visibleForTesting
  void handleResponse(NotificationResponse response) {
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['type'] != 'entitlement') return;

      _actionController.add(
        EntitlementNotificationAction(
          reason: decoded['reason'] as String?,
          eventId: decoded['eventId'] as String?,
        ),
      );
    } catch (_) {}
  }

  int _notificationIdFor(String? eventId) {
    if (eventId != null && eventId.isNotEmpty) {
      return eventId.hashCode & 0x7fffffff;
    }
    return 3000;
  }
}
