import 'dart:async';
import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import '../../features/notification/domain/entities/notification_category.dart';
import '../localization/localized_copy.dart';
import 'base_notification_presenter.dart';

/// Jenis aksi dari pemberitahuan sistem.
enum SystemNotificationActionType { open, disable }

/// Aksi yang diterima dari interaksi dengan pemberitahuan sistem.
class SystemNotificationAction {
  final SystemNotificationActionType type;
  final NotificationCategory? category;
  final String? notificationId;
  final String? verseKey;

  const SystemNotificationAction({
    required this.type,
    this.category,
    this.notificationId,
    this.verseKey,
  });
}

/// Presenter khusus untuk pemberitahuan sistem (mutiara ayat dan kabar pencapaian).
@lazySingleton
class SystemNotificationPresenter extends BaseNotificationPresenter {
  static const String disableActionId = 'disable_system_notification';

  final _actionController =
      StreamController<SystemNotificationAction>.broadcast();

  SystemNotificationPresenter() {
    BaseNotificationPresenter.globalResponses.listen(_handleResponse);
  }

  Stream<SystemNotificationAction> get onAction => _actionController.stream;

  @override
  PushChannelConfig get channelConfig => PushChannelConfig.system;

  Future<void> show({
    required String title,
    required String body,
    NotificationCategory? category,
    String? notificationId,
    String? verseKey,
  }) async {
    final isHikmah = category == NotificationCategory.hikmah;
    final l10n = await localizedCopy();

    return showNotification(
      id: _notificationIdFor(notificationId),
      title: title,
      body: body,
      payload: {
        'category': category?.wireValue,
        'notificationId': notificationId,
        'verseKey': verseKey,
      },
      actionId: isHikmah ? disableActionId : null,
      actionLabel: isHikmah ? l10n.notifActionDisableHikmah : null,
    );
  }

  Future<void> dismiss({String? notificationId}) {
    return cancelNotification(_notificationIdFor(notificationId));
  }

  void _handleResponse(NotificationResponse response) {
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      // Hanya tangani pemberitahuan sistem (memiliki atribut category)
      if (!decoded.containsKey('category')) return;

      final category = NotificationCategory.tryParse(
        decoded['category'] as String?,
      );
      final notificationId = decoded['notificationId'] as String?;
      final verseKey = decoded['verseKey'] as String?;

      final isDisable = response.actionId == disableActionId;
      _actionController.add(
        SystemNotificationAction(
          type: isDisable
              ? SystemNotificationActionType.disable
              : SystemNotificationActionType.open,
          category: category,
          notificationId: notificationId,
          verseKey: verseKey,
        ),
      );
    } catch (_) {}
  }

  int _notificationIdFor(String? notificationId) {
    if (notificationId != null && notificationId.isNotEmpty) {
      return notificationId.hashCode & 0x7fffffff;
    }
    return 2000;
  }
}
