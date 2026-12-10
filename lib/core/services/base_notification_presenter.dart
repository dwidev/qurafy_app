import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/generated/app_localizations.dart';
import '../localization/app_language.dart';
import '../localization/localized_copy.dart';

String _reminderChannelName(AppLocalizations l10n) =>
    l10n.notifChannelReminderName;

String _reminderChannelDescription(AppLocalizations l10n) =>
    l10n.notifChannelReminderDescription;

String _systemChannelName(AppLocalizations l10n) => l10n.notifChannelSystemName;

String _systemChannelDescription(AppLocalizations l10n) =>
    l10n.notifChannelSystemDescription;

String _subscriptionChannelName(AppLocalizations l10n) =>
    l10n.notifChannelSubscriptionName;

String _subscriptionChannelDescription(AppLocalizations l10n) =>
    l10n.notifChannelSubscriptionDescription;

/// Konfigurasi kanal notifikasi Android.
///
/// Nama dan deskripsi berupa fungsi salinan supaya kanal selalu mengikuti
/// bahasa aktif saat didaftarkan ulang.
class PushChannelConfig {
  final String id;
  final String Function(AppLocalizations) name;
  final String Function(AppLocalizations) description;

  const PushChannelConfig({
    required this.id,
    required this.name,
    required this.description,
  });

  static const reminder = PushChannelConfig(
    id: 'qurafy_reminders',
    name: _reminderChannelName,
    description: _reminderChannelDescription,
  );

  static const system = PushChannelConfig(
    id: 'qurafy_notifications',
    name: _systemChannelName,
    description: _systemChannelDescription,
  );

  static const subscription = PushChannelConfig(
    id: 'qurafy_subscription',
    name: _subscriptionChannelName,
    description: _subscriptionChannelDescription,
  );
}

/// Kelas dasar presenter notifikasi.
///
/// Mengelola satu instance [FlutterLocalNotificationsPlugin] bersama,
/// pendaftaran kanal Android, format styling detail notifikasi, dan penerusan
/// respons ke masing-masing subclass.
abstract class BaseNotificationPresenter {
  static FlutterLocalNotificationsPlugin? _plugin;
  static bool _pluginInitialized = false;
  static final _actionController =
      StreamController<NotificationResponse>.broadcast();

  /// Bahasa untuk teks notifikasi, diisi lewat [initialize].
  String _language = AppLanguage.defaultLanguage.code;

  /// Stream semua respons interaksi notifikasi (ketukan / tombol aksi).
  static Stream<NotificationResponse> get globalResponses =>
      _actionController.stream;

  /// Instance plugin bersama, `null` sebelum [ensurePluginInitialized] selesai.
  ///
  /// Dipakai fitur yang butuh menjadwalkan notifikasi sendiri (mis. alarm
  /// waktu sholat) supaya tidak membuat instance kedua yang berebut delegate
  /// platform dengan presenter yang sudah ada.
  static FlutterLocalNotificationsPlugin? get sharedPlugin => _plugin;

  /// Konfigurasi kanal Android untuk presenter turunan.
  PushChannelConfig get channelConfig;

  /// Memastikan plugin diinisialisasi sekali saja di tingkat aplikasi.
  static Future<void> ensurePluginInitialized() async {
    if (_pluginInitialized) return;

    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      await plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) {
          _actionController.add(response);
        },
      );

      _plugin = plugin;
      _pluginInitialized = true;
    } catch (error) {
      debugPrint('[BaseNotificationPresenter] initialize failed: $error');
    }
  }

  /// Inisialisasi plugin dan daftarkan kanal presenter ini.
  ///
  /// [language] datang dari pemanggil (main saat startup dan saat bahasa
  /// berganti). Mendaftarkan ulang id kanal yang sama dengan nama baru sudah
  /// cukup untuk mengganti nama kanal di Android.
  Future<void> initialize({required String language}) async {
    _language = language;
    await ensurePluginInitialized();

    try {
      final l10n = await activeCopy;
      final android = _plugin
          ?.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          channelConfig.id,
          channelConfig.name(l10n),
          description: channelConfig.description(l10n),
          importance: Importance.high,
        ),
      );
    } catch (error) {
      debugPrint('[$runtimeType] register channel failed: $error');
    }
  }

  /// Salinan ARB untuk bahasa yang diberikan ke [initialize].
  @protected
  Future<AppLocalizations> get activeCopy => localizationsFor(_language);

  /// Menampilkan notifikasi menggunakan kanal dan konfigurasi bersama.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    required Map<String, dynamic> payload,
    String? actionId,
    String? actionLabel,
  }) async {
    final plugin = _plugin;
    if (plugin == null) return;

    try {
      final l10n = await activeCopy;
      final notifDetail = NotificationDetails(
        android: AndroidNotificationDetails(
          channelConfig.id,
          channelConfig.name(l10n),
          channelDescription: channelConfig.description(l10n),
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            if (actionLabel != null && actionId != null)
              AndroidNotificationAction(
                actionId,
                actionLabel,
                showsUserInterface: true,
                cancelNotification: true,
              ),
          ],
        ),
        iOS: const DarwinNotificationDetails(),
      );

      final p = jsonEncode(payload);
      await plugin.show(id, title, body, notifDetail, payload: p);
    } catch (error) {
      debugPrint('[$runtimeType] show failed: $error');
    }
  }

  /// Menghapus notifikasi dari notification shade.
  Future<void> cancelNotification(int id) async {
    try {
      await _plugin?.cancel(id);
    } catch (error) {
      debugPrint('[$runtimeType] cancel failed: $error');
    }
  }
}
