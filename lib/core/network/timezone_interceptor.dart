import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

class TimezoneInterceptor extends Interceptor {
  static const _fallback = 'Asia/Jakarta';

  /// Batas umur cache: lewat dari ini zona dibaca ulang, sehingga pengguna
  /// yang berpindah zona tidak mengirim `X-Timezone` lama sampai app restart.
  static const _maxAge = Duration(hours: 12);

  static String? _cachedTimezone;
  static DateTime? _fetchedAt;
  static Future<String>? _inFlight;
  static int _epoch = 0;

  static Future<String> Function() _resolver = _readPlatformTimezone;
  static DateTime Function() _clock = DateTime.now;

  static Future<String> _readPlatformTimezone() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  @visibleForTesting
  static set platformResolver(Future<String> Function() resolver) {
    _resolver = resolver;
    invalidate();
  }

  @visibleForTesting
  static set clock(DateTime Function() clock) => _clock = clock;

  /// Buang cache (dipanggil saat app kembali ke depan: zona bisa berubah
  /// selama app di latar belakang).
  static void invalidate() {
    _cachedTimezone = null;
    _fetchedAt = null;
    _inFlight = null;
    _epoch++;
  }

  static Future<String> resolveClientTimezone() async {
    final value = _cachedTimezone;
    final fetchedAt = _fetchedAt;
    if (value != null &&
        fetchedAt != null &&
        _clock().difference(fetchedAt) < _maxAge) {
      return value;
    }
    final inFlight = _inFlight;
    if (inFlight != null) return inFlight;

    // Satu pembacaan platform untuk semua request yang berbarengan.
    final future = _fetch();
    _inFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight, future)) _inFlight = null;
    }
  }

  static Future<String> _fetch() async {
    final epoch = _epoch;
    String? zone;
    try {
      zone = await _resolver();
    } catch (_) {}
    if (zone == null || zone.isEmpty) zone = _fallback;
    // Hasil dari pembacaan sebelum `invalidate()` sudah basi.
    if (epoch == _epoch) {
      _cachedTimezone = zone;
      _fetchedAt = _clock();
    }
    return zone;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final timezone = await resolveClientTimezone();
    options.headers['X-Timezone'] = timezone;
    handler.next(options);
  }
}
