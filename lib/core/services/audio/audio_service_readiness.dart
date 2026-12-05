import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

/// Status inisialisasi `AudioService` yang sekarang berjalan setelah frame
/// pertama.
///
/// Pemutar yang memakai handler audio (notifikasi dan layar kunci) menunggu
/// lewat [waitUntilReady] dengan batas waktu, bukan menunggu selamanya bila
/// platform tidak pernah menjawab.
class AudioServiceReadiness {
  AudioServiceReadiness._();

  static const Duration defaultTimeout = Duration(seconds: 5);

  static Future<AudioHandler>? _pending;
  static bool _ready = false;

  /// Memulai `AudioService.init` sekali saja, lalu menunggu hasilnya.
  ///
  /// Mengembalikan `false` bila inisialisasi gagal atau melewati [timeout].
  /// Kegagalan tidak menghentikan aplikasi: pemanggil menampilkan pesan yang
  /// bisa dimengerti dan fitur lain tetap berjalan.
  static Future<bool> start(
    Future<AudioHandler> Function() starter, {
    Duration timeout = defaultTimeout,
  }) {
    final pending = _pending ??= starter();
    pending.then<void>(
      (_) => _ready = true,
      onError: (Object error) {
        debugPrint('[AudioService] inisialisasi gagal: $error');
      },
    );
    return _wait(pending, timeout);
  }

  /// Menunggu handler siap sebelum memakainya.
  ///
  /// `false` berarti belum/tidak pernah siap — pemanggil harus menampilkan
  /// kegagalan alih-alih menunggu tanpa batas.
  static Future<bool> waitUntilReady({Duration timeout = defaultTimeout}) {
    if (_ready) return Future.value(true);
    final pending = _pending;
    if (pending == null) return Future.value(false);
    return _wait(pending, timeout);
  }

  static Future<bool> _wait(
    Future<AudioHandler> pending,
    Duration timeout,
  ) async {
    try {
      await pending.timeout(timeout);
      _ready = true;
      return true;
    } on TimeoutException {
      debugPrint('[AudioService] inisialisasi melewati $timeout');
      return false;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  static void reset() {
    _pending = null;
    _ready = false;
  }
}
