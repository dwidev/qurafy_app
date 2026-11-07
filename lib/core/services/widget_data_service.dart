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
