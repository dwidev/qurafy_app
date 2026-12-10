import 'dart:async';
import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import '../../features/reminders/domain/entities/reminder_kind.dart';
import 'base_notification_presenter.dart';

/// Jenis aksi dari notifikasi pengingat.
enum ReminderNotificationActionType { open, disable }

/// Aksi yang diterima dari interaksi dengan notifikasi pengingat.
class ReminderNotificationAction {
  final ReminderNotificationActionType type;
  final ReminderKind? kind;
  final String? reminderLogId;

  const ReminderNotificationAction({
    required this.type,
    this.kind,
    this.reminderLogId,
  });
}

/// Presenter khusus untuk notifikasi pengingat membaca Al-Qur'an.
@lazySingleton
class ReminderNotificationPresenter extends BaseNotificationPresenter {
  static const String disableActionId = 'disable_reminder';

  final _actionController =
      StreamController<ReminderNotificationAction>.broadcast();

  ReminderNotificationPresenter() {
    BaseNotificationPresenter.globalResponses.listen(_handleResponse);
  }

  Stream<ReminderNotificationAction> get onAction => _actionController.stream;

  @override
  PushChannelConfig get channelConfig => PushChannelConfig.reminder;

  Future<void> show({
    required String title,
    required String body,
    ReminderKind? kind,
    String? reminderLogId,
  }) async {
    final l10n = await activeCopy;
    return showNotification(
      id: _notificationIdFor(kind, reminderLogId),
      title: title,
      body: body,
      payload: {'kind': kind?.wireValue, 'reminderLogId': reminderLogId},
      actionId: disableActionId,
      actionLabel: l10n.notifActionDisableReminder,
    );
  }

  Future<void> dismiss({ReminderKind? kind, String? reminderLogId}) {
    return cancelNotification(_notificationIdFor(kind, reminderLogId));
  }

  void _handleResponse(NotificationResponse response) {
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      // Hanya tangani notifikasi pengingat (bukan pemberitahuan sistem atau
      // kabar langganan).
      if (decoded.containsKey('category')) return;
      if (decoded['type'] == 'entitlement') return;

      final kind = ReminderKind.tryParse(decoded['kind'] as String?);
      final reminderLogId = decoded['reminderLogId'] as String?;

      final isDisable = response.actionId == disableActionId;
      _actionController.add(
        ReminderNotificationAction(
          type: isDisable
              ? ReminderNotificationActionType.disable
              : ReminderNotificationActionType.open,
          kind: kind,
          reminderLogId: reminderLogId,
        ),
      );
    } catch (_) {}
  }

  int _notificationIdFor(ReminderKind? kind, String? reminderLogId) {
    if (reminderLogId != null && reminderLogId.isNotEmpty) {
      return reminderLogId.hashCode & 0x7fffffff;
    }
    return (kind?.index ?? ReminderKind.daily.index) + 1000;
  }
}
