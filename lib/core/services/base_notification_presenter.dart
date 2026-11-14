import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Konfigurasi kanal notifikasi Android.
class PushChannelConfig {
  final String id;
  final String name;
  final String description;

  const PushChannelConfig({
    required this.id,
    required this.name,
    required this.description,
  });

  static const reminder = PushChannelConfig(
    id: 'qurafy_reminders',
    name: 'Pengingat Qurafy',
    description: 'Pengingat membaca Al-Qur’an dari rencana khatam.',
  );

  static const system = PushChannelConfig(
    id: 'qurafy_notifications',
    name: 'Pemberitahuan Qurafy',
    description: 'Mutiara ayat harian dan kabar pencapaian.',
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
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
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
  Future<void> initialize() async {
    await ensurePluginInitialized();

    try {
      final android = _plugin
          ?.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          channelConfig.id,
          channelConfig.name,
          description: channelConfig.description,
          importance: Importance.high,
        ),
      );
    } catch (error) {
      debugPrint('[$runtimeType] register channel failed: $error');
    }
  }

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
      final notifDetail = NotificationDetails(
        android: AndroidNotificationDetails(
          channelConfig.id,
          channelConfig.name,
          channelDescription: channelConfig.description,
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
