import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/services/audio/quran_word_audio_player_service.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/audio/quran_word_audio_cubit.dart';

void main() {
  group('QuranWordAudioPlayerService', () {
    test('wbwAudioUrl memformat url CDN per kata dengan padding 3 digit', () {
      expect(
        QuranWordAudioPlayerService.wbwAudioUrl('1:1', 1),
        'https://audio.qurancdn.com/wbw/001_001_001.mp3',
      );
      expect(
        QuranWordAudioPlayerService.wbwAudioUrl('2:255', 12),
        'https://audio.qurancdn.com/wbw/002_255_012.mp3',
      );
      expect(
        QuranWordAudioPlayerService.wbwAudioUrl('114:6', 3),
        'https://audio.qurancdn.com/wbw/114_006_003.mp3',
      );
    });

    test(
      'wbwAudioUrl mengembalikan string kosong bila format verseKey invalid',
      () {
        expect(QuranWordAudioPlayerService.wbwAudioUrl('invalid', 1), '');
      },
    );
  });

  group('QuranWordAudioState', () {
    test('menghitung progress audio dengan benar', () {
      const stateZero = QuranWordAudioState();
      expect(stateZero.progress, 0.0);

      const stateHalf = QuranWordAudioState(
        position: Duration(milliseconds: 1500),
        duration: Duration(milliseconds: 3000),
      );
      expect(stateHalf.progress, 0.5);

      const stateFull = QuranWordAudioState(
        position: Duration(milliseconds: 3200),
        duration: Duration(milliseconds: 3000),
      );
      expect(stateFull.progress, 1.0);
    });
  });
}
