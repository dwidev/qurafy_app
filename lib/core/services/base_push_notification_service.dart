import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

/// Kelas dasar pembungkus `FirebaseMessaging`.
///
/// Menyediakan operasi inti FCM bersama: inisialisasi opsi foreground,
/// pengambilan token perangkat, stream refresh token, deteksi platform, dan
/// stream pesan foreground.
@lazySingleton
class BasePushNotificationService {
  static bool _initialized = false;
  static Future<void>? _initializing;

  FirebaseMessaging get messaging => FirebaseMessaging.instance;

  bool get isAvailable => _initialized;

  /// Menyiapkan opsi notifikasi foreground di level aplikasi.
  ///
  /// Bisa dipanggil dari jalur startup setelah frame pertama dan dari
  /// pemanggil yang lebih awal; yang kedua menunggu proses yang sedang
  /// berjalan, bukan memulainya ulang atau membaca pesan pembuka terlalu dini.
  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initializing ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
      _initialized = true;
    } catch (error) {
      debugPrint('[$runtimeType] initialize failed: $error');
      _initialized = false;
    } finally {
      _initializing = null;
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
      return await messaging.getToken();
    } catch (error) {
      debugPrint('[$runtimeType] getToken failed: $error');
      return null;
    }
  }

  /// Stream token baru setiap kali FCM memperbarui token perangkat.
  Stream<String> get onTokenRefresh => messaging.onTokenRefresh;

  /// Pesan yang tiba saat aplikasi sedang di depan (foreground).
  Stream<RemoteMessage> get onForegroundMessage => FirebaseMessaging.onMessage;

  /// Apakah aplikasi benar-benar sedang di depan.
  ///
  /// Dipakai untuk memutuskan perlu-tidaknya merender notifikasi sendiri.
  /// Pesan yang tiba saat aplikasi di latar sudah ditampilkan sistem operasi;
  /// merendernya lagi di aplikasi menghasilkan dua kartu untuk satu peristiwa.
  /// Keadaan lifecycle di sini lebih bisa dipercaya daripada deteksi plugin,
  /// yang menebak lewat `getRunningAppProcesses` dan bisa keliru saat proses
  /// aplikasi masih hidup di latar.
  bool get isAppInForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  /// Pembeda jalur payload: hanya notifikasi sistem yang membawa `category`.
  bool isSystemNotification(Map<String, dynamic> data) =>
      data['category'] != null && !isEntitlement(data);

  /// Peristiwa entitlement langganan punya jalurnya sendiri.
  bool isEntitlement(Map<String, dynamic> data) =>
      data['type'] == 'entitlement';

  /// Helper untuk membaca initial message dari platform sesuai kondisi filter.
  ///
  /// Inisialisasi ditunggu lebih dulu: pesan pembuka hanya boleh dibaca setelah
  /// service siap, walau startup memindahkan inisialisasi ke setelah frame
  /// pertama.
  Future<T?> getInitialPayload<T>(
    T Function(Map<String, dynamic> data) build, {
    required bool Function(Map<String, dynamic> data) accept,
  }) async {
    await initialize();

    try {
      final message = await messaging.getInitialMessage();
      if (message == null) return null;
      if (!accept(message.data)) return null;
      return build(message.data);
    } catch (error) {
      debugPrint('[$runtimeType] getInitialMessage failed: $error');
      return null;
    }
  }
}
