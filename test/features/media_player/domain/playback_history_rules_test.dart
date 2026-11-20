import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/media_player/domain/entities/ambient_sound.dart';
import 'package:qurafy_app/features/media_player/domain/entities/playback_history_entry.dart';
import 'package:qurafy_app/features/media_player/domain/utils/playback_history_rules.dart';

PlaybackHistoryEntry entry({
  required int surahNumber,
  int reciterId = 7,
  int day = 1,
  AmbientSound ambient = AmbientSound.none,
}) {
  return PlaybackHistoryEntry(
    surahNumber: surahNumber,
    surahName: 'Surah $surahNumber',
    reciterId: reciterId,
    reciterName: 'Qari $reciterId',
    ambient: ambient,
    playedAt: DateTime(2026, 11, day),
  );
}

void main() {
  group('mergePlaybackHistory', () {
    test('menaruh entri baru di depan', () {
      final merged = [entry(surahNumber: 1, reciterId: 1)]
          .mergedWith(entry(surahNumber: 2));

      expect(merged.map((e) => e.surahNumber), [2, 1]);
    });

    test('qari yang sama menggantikan surah lamanya', () {
      final merged = [entry(surahNumber: 1)].mergedWith(entry(surahNumber: 2));

      expect(merged.length, 1);
      expect(merged.first.surahNumber, 2);
    });

    test('mencatat ulang qari yang sama hanya memperbarui waktunya', () {
      final merged = [
        entry(surahNumber: 1, day: 1),
        entry(surahNumber: 2, reciterId: 1),
      ].mergedWith(entry(surahNumber: 1, day: 3, ambient: AmbientSound.rain));

      expect(merged.length, 2);
      expect(merged.first.surahNumber, 1);
      expect(merged.first.playedAt, DateTime(2026, 11, 3));
      expect(merged.first.ambient, AmbientSound.rain);
    });

    test('qari berbeda tetap jadi baris sendiri', () {
      final merged = [entry(surahNumber: 1, reciterId: 1)]
          .mergedWith(entry(surahNumber: 1, reciterId: 7));

      expect(merged.length, 2);
    });

    test('memotong daftar sesuai limit', () {
      final merged = [
        for (var i = 1; i <= 5; i++) entry(surahNumber: i, reciterId: i),
      ].mergedWith(entry(surahNumber: 9, reciterId: 9), limit: 3);

      expect(merged.map((e) => e.surahNumber), [9, 1, 2]);
    });
  });
}
