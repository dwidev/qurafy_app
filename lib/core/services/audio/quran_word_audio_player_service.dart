import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import 'base_audio_player_service.dart';

/// Layanan pemutar audio per kata (Word-by-Word / WBW).
///
/// Menggunakan URL audio resmi QuranCDN berdasarkan nomor surah, ayat, dan kata:
/// https://audio.qurancdn.com/wbw/{surah}_{verse}_{word}.mp3
@lazySingleton
class QuranWordAudioPlayerService extends BaseAudioPlayerService {
  String? _currentVerseKey;
  int? _currentWordPosition;

  String? get currentVerseKey => _currentVerseKey;
  int? get currentWordPosition => _currentWordPosition;

  /// Membangun URL audio per kata (WBW) dari [verseKey] dan [wordPosition].
  ///
  /// Contoh: wbwAudioUrl("1:1", 1) -> "https://audio.qurancdn.com/wbw/001_001_001.mp3"
  static String wbwAudioUrl(String verseKey, int wordPosition) {
    final parts = verseKey.split(':');
    if (parts.length < 2) return '';
    final surah = int.tryParse(parts[0]);
    final verse = int.tryParse(parts[1]);
    if (surah == null || verse == null) return '';

    String p(int n) => n.toString().padLeft(3, '0');
    return 'https://audio.qurancdn.com/wbw/${p(surah)}_${p(verse)}_${p(wordPosition)}.mp3';
  }

  /// Memuat dan memutar audio untuk kata tertentu pada ayat [verseKey].
  Future<bool> playWord({
    required String verseKey,
    required int wordPosition,
  }) async {
    final url = wbwAudioUrl(verseKey, wordPosition);
    if (url.isEmpty) return false;

    final isSameWord =
        _currentVerseKey == verseKey && _currentWordPosition == wordPosition;
    _currentVerseKey = verseKey;
    _currentWordPosition = wordPosition;

    try {
      // Jika kata yang sama diputar ulang, rewind posisi ke 0 dan putar lagi
      if (isSameWord && player.audioSource != null) {
        try {
          await player.seek(Duration.zero);
          await player.play();
          return true;
        } catch (_) {
          // Fallback memuat ulang url jika seek gagal
        }
      }

      await player.stop();
      await player.setUrl(url);
      await player.seek(Duration.zero);
      await player.play();
      return true;
    } catch (e) {
      debugPrint('QuranWordAudioPlayerService error: $e');
      return false;
    }
  }

  @override
  Future<void> stop() async {
    _currentVerseKey = null;
    _currentWordPosition = null;
    await super.stop();
  }
}
