import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../features/reminders/domain/entities/reminder_push_payload.dart';

/// Pembungkus `FirebaseMessaging`.
///
/// Service ini hanya menerjemahkan kejadian platform menjadi Dart — ia tidak
/// menyentuh repository atau use case, sehingga keputusan tentang apa yang
/// dilakukan saat token berubah atau notifikasi diketuk tetap berada di satu
/// tempat di lapisan presentation.
///
/// Seluruh pemanggilan dibungkus percobaan: aplikasi tetap harus jalan di
/// lingkungan pengembangan tanpa konfigurasi native Firebase.
@lazySingleton
class PushNotificationService {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  bool _available = false;

  /// Apakah Firebase Messaging benar-benar siap di perangkat ini.
  bool get isAvailable => _available;

  /// Menyiapkan kanal pesan dan menandai service siap. Aman dipanggil
  /// berkali-kali.
  Future<void> initialize() async {
    if (_available) return;

    try {
      // Pesan yang tiba saat aplikasi di depan tidak ditampilkan sistem;
      // aplikasi merendernya sendiri supaya tombol aksi bisa dipasang.
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
      _available = true;
    } catch (error) {
      debugPrint('[PushNotificationService] initialize failed: $error');
      _available = false;
    }
  }

  /// Nama platform sesuai himpunan yang dikenal `POST /reminders/devices`.
  static String get platformName {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'web';
  }

  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (error) {
      debugPrint('[PushNotificationService] getToken failed: $error');
      return null;
    }
  }

  /// Token baru setiap kali FCM memperbaruinya. Token cukup didaftarkan ulang
  /// saat kejadian ini; memanggil pendaftaran berulang hanya menyegarkan.
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  /// Notifikasi diketuk saat aplikasi sudah berjalan.
  Stream<ReminderPushPayload> get onNotificationOpened => FirebaseMessaging
      .onMessageOpenedApp
      .map((message) => ReminderPushPayload.fromData(message.data));

  /// Notifikasi yang membuka aplikasi dari keadaan mati.
  Future<ReminderPushPayload?> getInitialMessage() async {
    try {
      final message = await _messaging.getInitialMessage();
      if (message == null) return null;
      return ReminderPushPayload.fromData(message.data);
    } catch (error) {
      debugPrint('[PushNotificationService] getInitialMessage failed: $error');
      return null;
    }
  }

  /// Pesan yang tiba saat aplikasi sedang di depan.
  ///
  /// Pesannya dibawa utuh: `title` dan `body` disusun server dan harus
  /// ditampilkan apa adanya, tidak pernah disusun ulang di aplikasi.
  Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;
}
