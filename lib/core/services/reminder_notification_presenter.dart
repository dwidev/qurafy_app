import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import '../../features/reminders/domain/entities/reminder_kind.dart';

/// Aksi yang bisa datang dari notifikasi pengingat.
enum ReminderNotificationActionType { open, disable }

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

/// Merender notifikasi pengingat dan meneruskan aksinya.
///
/// Notifikasi hanya dirender sendiri saat pesannya tiba ketika aplikasi di
/// depan: pada keadaan lain Android menampilkan notifikasi dari blok
/// `notification` FCM lewat system tray, dan merender satu lagi di sini hanya
/// akan menggandakannya. Tombol "Matikan pengingat" karenanya hanya ada pada
/// notifikasi yang lahir dari jalur ini.
///
/// Tombolnya sengaja membuka aplikasi (`showsUserInterface: true`). Alternatif
/// senyap hanya bekerja selama proses aplikasi masih hidup, dan tombol yang
/// diam-diam gagal lebih buruk daripada satu ketukan yang membuka aplikasi.
@lazySingleton
class ReminderNotificationPresenter {
  static const String channelId = 'qurafy_reminders';
  static const String channelName = 'Pengingat Qurafy';
  static const String channelDescription =
      'Pengingat membaca Al-Qur’an dari rencana khatam.';
  static const String disableActionId = 'disable_reminder';
  static const String disableActionLabel = 'Matikan pengingat';

  final _actionController =
      StreamController<ReminderNotificationAction>.broadcast();

  FlutterLocalNotificationsPlugin? _plugin;
  bool _initialized = false;

  Stream<ReminderNotificationAction> get onAction => _actionController.stream;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );

      await plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _handleResponse,
      );

      await plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              channelId,
              channelName,
              description: channelDescription,
              importance: Importance.high,
            ),
          );

      _plugin = plugin;
      _initialized = true;
    } catch (error) {
      debugPrint('[ReminderNotificationPresenter] initialize failed: $error');
    }
  }

  /// Menampilkan notifikasi dengan teks dari server apa adanya.
  ///
  /// [reminderLogId] ikut dibawa supaya ketukan bisa dicatat ke server, dan
  /// [kind] supaya tombol matikan tahu jenis mana yang dipadamkan tanpa perlu
  /// membaca keadaan lebih dulu.
  Future<void> show({
    required String title,
    required String body,
    ReminderKind? kind,
    String? reminderLogId,
  }) async {
    final plugin = _plugin;
    if (plugin == null) return;

    final payload = jsonEncode({
      'kind': kind?.wireValue,
      'reminderLogId': reminderLogId,
    });

    try {
      await plugin.show(
        _notificationIdFor(kind, reminderLogId),
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            actions: const [
              AndroidNotificationAction(
                disableActionId,
                disableActionLabel,
                showsUserInterface: true,
                cancelNotification: true,
              ),
            ],
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: payload,
      );
    } catch (error) {
      debugPrint('[ReminderNotificationPresenter] show failed: $error');
    }
  }

  /// Membuang notifikasi dari shade, dipakai setelah tombol matikan ditekan.
  Future<void> dismiss({ReminderKind? kind, String? reminderLogId}) async {
    try {
      await _plugin?.cancel(_notificationIdFor(kind, reminderLogId));
    } catch (error) {
      debugPrint('[ReminderNotificationPresenter] dismiss failed: $error');
    }
  }

  void _handleResponse(NotificationResponse response) {
    final actionId = response.actionId;
    final payload = _decodePayload(response.payload);

    if (actionId == disableActionId) {
      _actionController.add(
        ReminderNotificationAction(
          type: ReminderNotificationActionType.disable,
          kind: payload.kind,
          reminderLogId: payload.reminderLogId,
        ),
      );
      return;
    }

    _actionController.add(
      ReminderNotificationAction(
        type: ReminderNotificationActionType.open,
        kind: payload.kind,
        reminderLogId: payload.reminderLogId,
      ),
    );
  }

  ReminderNotificationAction _decodePayload(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const ReminderNotificationAction(
        type: ReminderNotificationActionType.open,
      );
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return ReminderNotificationAction(
        type: ReminderNotificationActionType.open,
        kind: ReminderKind.tryParse(decoded['kind'] as String?),
        reminderLogId: decoded['reminderLogId'] as String?,
      );
    } catch (_) {
      return const ReminderNotificationAction(
        type: ReminderNotificationActionType.open,
      );
    }
  }

  /// Satu notifikasi per jenis. Tanpa ini, pengingat `daily` hari ini dan
  /// besok akan saling menimpa di shade.
  int _notificationIdFor(ReminderKind? kind, String? reminderLogId) {
    if (reminderLogId != null && reminderLogId.isNotEmpty) {
      return reminderLogId.hashCode & 0x7fffffff;
    }
    return (kind?.index ?? ReminderKind.daily.index) + 1000;
  }
}
