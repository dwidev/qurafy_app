import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';
import 'package:video_player/video_player.dart';

import 'base_video_player_service.dart';

/// Pemutar video latar untuk suara ambient.
///
/// Klip diputar tanpa suara dan berulang. Controller lama tidak dibuang sampai
/// controller baru selesai diinisialisasi, lalu dibuang pada frame berikutnya
/// agar tidak ada widget yang memakai controller yang sudah di-`dispose()`.
@lazySingleton
class AmbientVideoPlayerService extends BaseVideoPlayerService {
  String? _currentUrl;

  /// Memuat [url] dan menandainya siap dirender. Tidak menunggu sampai frame
  /// pertama bergerak — widget langsung menampilkan `VideoPlayer` setelah
  /// `initialize()` selesai, sama seperti pemutar video biasa.
  Future<bool> prepare(String url) async {
    final current = controller;
    if (_currentUrl == url && current != null && current.value.isInitialized) {
      return true;
    }

    final next = VideoPlayerController.networkUrl(
      Uri.parse(url),
      // Video latar tanpa suara tidak boleh mengambil audio focus. Tanpa ini,
      // ExoPlayer di Android melawan pemutar murottal/latar: video terhenti
      // sesaat dan murottal ikut ter-pause/resume. iOS tidak punya audio focus,
      // jadi dibiarkan seperti semula.
      videoPlayerOptions: Platform.isAndroid
          ? VideoPlayerOptions(mixWithOthers: true)
          : null,
    );
    try {
      await next.setLooping(true);
      await next.setVolume(0.0);
      await next.initialize();
    } catch (error) {
      debugPrint('Video latar gagal dimuat: $error');
      await next.dispose();
      return false;
    }

    final previous = controller;
    controller = next;
    _currentUrl = url;

    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (controller != previous) previous.dispose();
      });
    }
    return true;
  }

  @override
  Future<void> dispose() async {
    _currentUrl = null;
    await super.dispose();
  }
}
