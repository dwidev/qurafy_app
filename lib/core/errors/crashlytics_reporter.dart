import 'package:dio/dio.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'error_sanitizer.dart';

/// Satu pintu pelaporan kegagalan ke Crashlytics.
///
/// Semua laporan non-fatal lewat sini supaya bentuknya seragam dan tidak ada
/// rahasia (header Authorization, token, cookie, email, nomor telepon) yang
/// ikut terkirim. Pesan asli dipertahankan — hanya bagian sensitif yang
/// diganti — karena laporan yang diganti "Terjadi kesalahan" tidak bisa
/// ditelusuri.
class CrashlyticsReporter {
  CrashlyticsReporter._();

  /// Panjang maksimum body respons yang disimpan, cukup untuk pesan galat API
  /// tanpa membuat laporan membengkak.
  static const int maxBodyLength = 1000;

  /// Kegagalan HTTP non-2xx beserta body respons apa adanya.
  static Future<void> reportHttpError(DioException error) async {
    final response = error.response;
    if (response == null) return;

    final options = error.requestOptions;
    final status = response.statusCode;
    final body = _trim(response.data);
    final message = sanitizeForCrashlytics(
      '${options.method} ${options.uri} -> $status\n$body',
    );

    await _record(
      _ReportedError(message),
      error.stackTrace,
      reason: sanitizeForCrashlytics(
        'http ${options.method} ${options.uri} $status',
      ),
    );
  }

  /// Exception sisi Flutter, dikirim apa adanya (setelah disanitasi) dengan
  /// stack trace-nya.
  static Future<void> reportException(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) async {
    final message = sanitizeForCrashlytics(error.toString());
    await _record(_ReportedError(message), stack, fatal: fatal);
  }

  /// Kesalahan framework Flutter (`FlutterError.onError`).
  ///
  /// Framework sudah menandai tingkat keparahannya, jadi laporan lama yang
  /// fatal tetap fatal.
  static Future<void> reportFlutterError(FlutterErrorDetails details) async {
    final message = sanitizeForCrashlytics(details.exceptionAsString());
    await _record(
      _ReportedError(message),
      details.stack ?? StackTrace.current,
      reason: details.library,
    );
  }

  static Future<void> _record(
    Object error,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: reason,
        fatal: fatal,
      );
    } catch (failure) {
      if (kDebugMode) {
        debugPrint('Crashlytics unavailable: $failure');
      }
    }
  }

  static String _trim(Object? body) {
    final text = body?.toString() ?? '';
    return text.length <= maxBodyLength
        ? text
        : '${text.substring(0, maxBodyLength)}…';
  }
}

/// Teks yang sudah disanitasi, dibungkus agar Crashlytics mencatat pesan asli
/// alih-alih `toString()` milik exception yang mungkin masih memuat rahasia.
class _ReportedError implements Exception {
  final String message;

  const _ReportedError(this.message);

  @override
  String toString() => message;
}
