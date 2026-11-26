import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:qurafy_app/core/constants/app_identity.dart';

/// Jembatan data ke widget iOS lewat App Group `group.app.qurafy.quran`.
///
/// Widget di-render proses terpisah yang tidak bisa memakai Dart, `adhan`, atau
/// Dio. Aplikasi menulis snapshot JSON lewat MethodChannel, lalu widget native
/// hanya membaca dan menggambar. Snapshot yang basi lebih baik daripada widget
/// kosong: data terakhir yang benar tetap tampil sampai aplikasi dibuka lagi.
///
/// Satu turunan per modul (`PrayerWidgetDataService`,
/// `KhatamWidgetDataService`, …) yang mendefinisikan payload dan nama method
/// native-nya sendiri. Turunan dipanggil dari usecase, bukan dari bloc.
abstract class WidgetDataService {
  static const MethodChannel _channel = MethodChannel(
    AppIdentity.widgetsChannel,
  );

  /// Hanya iOS yang punya widget berbasis App Group saat ini. Platform lain
  /// menjadi tanpa efek supaya pemanggil tidak perlu bercabang.
  bool get _isSupported => Platform.isIOS;

  /// Kirim snapshot JSON ke widget. Kegagalan diabaikan: widget best-effort,
  /// bukan bagian dari alur ibadah.
  @protected
  Future<void> writeSnapshot(String method, Map<String, Object> data) async {
    if (!_isSupported) return;

    try {
      await _channel.invokeMethod(method, {'payload': jsonEncode(data)});
    } catch (error) {
      debugPrint('[WidgetDataService] Gagal menulis $method: $error');
    }
  }

  /// Kembalikan widget ke empty state.
  @protected
  Future<void> clearSnapshot(String method) async {
    if (!_isSupported) return;

    try {
      await _channel.invokeMethod(method);
    } catch (error) {
      debugPrint('[WidgetDataService] Gagal menghapus $method: $error');
    }
  }

  @protected
  String date(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  @protected
  String hourMinute(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
