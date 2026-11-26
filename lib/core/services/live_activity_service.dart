import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:qurafy_app/core/constants/app_identity.dart';

/// Bridge ke Live Activity native: `ActivityKit` di iOS, notifikasi persisten
/// di Android.
///
/// Dua platform memakai channel yang sama (`app.qurafy.quran/live_activity`) dan
/// method yang sama, jadi pemanggilnya (`PhysicalTimerShell`) tidak perlu tahu
/// sedang berjalan di platform mana. Yang berbeda hanya bentuk visualnya:
/// `LiveActivityManager.swift` menggambar kartu Lock Screen lewat ActivityKit,
/// `LiveActivityManager.kt` memasang notifikasi yang muncul di lock screen
/// Android.
///
/// Setiap kegagalan ditelan dan dicatat lewat `debugPrint`: Live Activity adalah
/// penanda best-effort, bukan bagian dari alur sesi. Sesi baca tetap harus
/// berjalan walau kartunya gagal muncul.
@lazySingleton
class LiveActivityService {
  static const MethodChannel _channel = MethodChannel(
    AppIdentity.liveActivityChannel,
  );

  /// Platform yang punya padanan Live Activity. Selain keduanya (desktop, web)
  /// service ini menjadi tanpa efek.
  bool get _isSupported => Platform.isIOS || Platform.isAndroid;

  bool isStart = false;

  /// `startTimeMillis` adalah **anchor tampilan** kartu, bukan jam mulai sesi:
  /// kartu iOS menghitung naik dari nilai ini, jadi sesi hasil recovery harus
  /// mengirim `now - elapsed` supaya tidak mulai dari 00:00.
  Future<void> startPhysicalTimer({
    required String scheduleId,
    required int startTimeMillis,
    required String planTitle,
    required String dayInfo,
    required String startSurahName,
    required int startVerse,
    required String endSurahName,
    required int endVerse,
  }) async {
    if (!_isSupported || isStart) return;

    try {
      debugPrint(
        '[LiveActivityService] Invoking startTimer for $scheduleId: $planTitle, $dayInfo ($startSurahName $startVerse → $endSurahName $endVerse)',
      );
      await _channel.invokeMethod('startTimer', {
        'scheduleId': scheduleId,
        'startTimeMillis': startTimeMillis,
        'planTitle': planTitle,
        'dayInfo': dayInfo,
        'startSurahName': startSurahName,
        'startVerse': startVerse,
        'endSurahName': endSurahName,
        'endVerse': endVerse,
      });
      isStart = true;
    } catch (e) {
      debugPrint('[LiveActivityService] Error starting Live Activity: $e');
    }
  }

  Future<void> pausePhysicalTimer({
    required int elapsedSeconds,
    String targetTitle = '',
  }) async {
    if (!_isSupported || !isStart) return;

    try {
      await _channel.invokeMethod('pauseTimer', {
        'elapsedSeconds': elapsedSeconds,
        'targetTitle': targetTitle,
      });
      isStart = false;
    } catch (e) {
      debugPrint('[LiveActivityService] Error pausing Live Activity: $e');
    }
  }

  /// `newStartTimeMillis` juga anchor tampilan: kirim `now - elapsed` agar
  /// timer melanjutkan angka, bukan mengulang dari 00:00.
  Future<void> resumePhysicalTimer({
    required int elapsedSeconds,
    required int newStartTimeMillis,
    String targetTitle = '',
  }) async {
    if (!_isSupported || isStart) return;

    try {
      await _channel.invokeMethod('resumeTimer', {
        'elapsedSeconds': elapsedSeconds,
        'newStartTimeMillis': newStartTimeMillis,
        'targetTitle': targetTitle,
      });
      isStart = true;
    } catch (e) {
      debugPrint('[LiveActivityService] Error resuming Live Activity: $e');
    }
  }

  Future<void> endPhysicalTimer() async {
    if (!_isSupported) return;

    try {
      await _channel.invokeMethod('endTimer');
      isStart = false;
    } catch (e) {
      debugPrint('[LiveActivityService] Error ending Live Activity: $e');
    }
  }
}
