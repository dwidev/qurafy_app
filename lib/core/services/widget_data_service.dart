import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../features/prayer_time/domain/entities/prayer_schedule.dart';

/// Jembatan data ke widget iOS lewat App Group `group.id.qurafy.app`.
///
/// Widget di-render proses terpisah yang tidak bisa memakai Dart, `adhan`, atau
/// Dio. Aplikasi menulis snapshot JSON lewat MethodChannel, lalu
/// `PrayerWidget.swift` hanya membaca dan menggambar. Snapshot yang basi lebih
/// baik daripada widget kosong: jadwal terakhir yang benar tetap tampil sampai
/// aplikasi dibuka lagi.
@lazySingleton
class WidgetDataService {
  static const MethodChannel _channel = MethodChannel('com.qurafy.app/widgets');

  /// Hanya iOS yang punya widget berbasis App Group saat ini. Platform lain
  /// menjadi tanpa efek supaya pemanggil tidak perlu bercabang.
  bool get _isSupported => Platform.isIOS;

  Future<void> updatePrayerSchedule(List<PrayerSchedule> week) async {
    if (!_isSupported || week.isEmpty) return;

    try {
      final payload = jsonEncode({
        'city': week.first.locationName,
        'days': [
          for (final day in week)
            {
              'date': _date(day.subuh),
              'subuh': _hourMinute(day.subuh),
              'terbit': _hourMinute(day.terbit),
              'dzuhur': _hourMinute(day.dzuhur),
              'ashar': _hourMinute(day.ashar),
              'maghrib': _hourMinute(day.maghrib),
              'isya': _hourMinute(day.isya),
            },
        ],
      });
      await _channel.invokeMethod('updatePrayerSchedule', {'payload': payload});
    } catch (error) {
      debugPrint('[WidgetDataService] Gagal memperbarui jadwal sholat: $error');
    }
  }

  Future<void> updateKhatamPlan({
    required String name,
    required int day,
    required int totalDays,
    required int percent,
    required int daysRemaining,
    required int streak,
    required String todayStartSurah,
    required String todayStartSurahArabic,
    required int todayStartVerse,
    required String todayEndSurah,
    required String todayEndSurahArabic,
    required int todayEndVerse,
    required bool todayCompleted,
    required bool isPaused,
    required List<Map<String, Object>> nextSchedules,
  }) async {
    if (!_isSupported) return;

    try {
      final payload = jsonEncode({
        'name': name,
        'day': day,
        'totalDays': totalDays,
        'percent': percent,
        'daysRemaining': daysRemaining,
        'streak': streak,
        'todayStartSurah': todayStartSurah,
        'todayStartSurahArabic': todayStartSurahArabic,
        'todayStartVerse': todayStartVerse,
        'todayEndSurah': todayEndSurah,
        'todayEndSurahArabic': todayEndSurahArabic,
        'todayEndVerse': todayEndVerse,
        'todayCompleted': todayCompleted,
        'isPaused': isPaused,
        'nextSchedules': nextSchedules,
      });
      await _channel.invokeMethod('updateKhatamPlan', {'payload': payload});
    } catch (error) {
      debugPrint('[WidgetDataService] Gagal memperbarui plan khatam: $error');
    }
  }

  Future<void> clearKhatamPlan() async {
    if (!_isSupported) return;

    try {
      await _channel.invokeMethod('clearKhatamPlan');
    } catch (error) {
      debugPrint('[WidgetDataService] Gagal menghapus plan khatam: $error');
    }
  }

  String _date(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  String _hourMinute(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
