import '../../domain/entities/ambient_sound.dart';
import '../../domain/entities/playback_history_entry.dart';

/// Pemetaan satu [PlaybackHistoryEntry] ke JSON dan sebaliknya.
///
/// Entri yang bentuknya tidak lengkap dianggap rusak dan dilewati oleh
/// pemanggil, jadi satu baris lama tidak menghapus seluruh riwayat.
abstract final class PlaybackHistoryModel {
  static PlaybackHistoryEntry? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;

    final surahNumber = raw['surahNumber'];
    final surahName = raw['surahName'];
    final reciterId = raw['reciterId'];
    final reciterName = raw['reciterName'];
    final playedAt = DateTime.tryParse(raw['playedAt'] as String? ?? '');

    if (surahNumber is! int ||
        surahName is! String ||
        reciterId is! int ||
        reciterName is! String ||
        playedAt == null) {
      return null;
    }

    return PlaybackHistoryEntry(
      surahNumber: surahNumber,
      surahName: surahName,
      reciterId: reciterId,
      reciterName: reciterName,
      ambient: _ambient(raw['ambient']),
      playedAt: playedAt,
    );
  }

  static Map<String, dynamic> toJson(PlaybackHistoryEntry entry) {
    return {
      'surahNumber': entry.surahNumber,
      'surahName': entry.surahName,
      'reciterId': entry.reciterId,
      'reciterName': entry.reciterName,
      'ambient': entry.ambient.name,
      'playedAt': entry.playedAt.toIso8601String(),
    };
  }

  static AmbientSound _ambient(Object? raw) {
    for (final sound in AmbientSound.values) {
      if (sound.name == raw) return sound;
    }
    return AmbientSound.none;
  }
}
