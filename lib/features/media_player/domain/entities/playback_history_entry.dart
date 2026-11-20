import 'package:equatable/equatable.dart';

import 'ambient_sound.dart';
import 'player_track.dart';

/// Satu qari yang pernah benar-benar diputar, beserta surah terakhir dan suara
/// latar yang menyertainya.
///
/// Kunci keunikannya adalah [reciterId]: satu qari hanya punya satu baris
/// riwayat, dan memutar surah lain dari qari itu menggantikan baris lama.
/// Memasang suara latar saat audio berbunyi juga memperbarui baris tersebut.
class PlaybackHistoryEntry extends Equatable {
  final int surahNumber;
  final String surahName;
  final int reciterId;
  final String reciterName;
  final AmbientSound ambient;
  final DateTime playedAt;

  const PlaybackHistoryEntry({
    required this.surahNumber,
    required this.surahName,
    required this.reciterId,
    required this.reciterName,
    required this.ambient,
    required this.playedAt,
  });

  factory PlaybackHistoryEntry.fromTrack(
    PlayerTrack track, {
    required AmbientSound ambient,
    required DateTime playedAt,
  }) {
    return PlaybackHistoryEntry(
      surahNumber: track.surah.number,
      surahName: track.surah.name,
      reciterId: track.reciter.id,
      reciterName: track.reciter.displayName,
      ambient: ambient,
      playedAt: playedAt,
    );
  }

  bool hasSameReciterAs(PlaybackHistoryEntry other) {
    return reciterId == other.reciterId;
  }

  @override
  List<Object?> get props => [
    surahNumber,
    surahName,
    reciterId,
    reciterName,
    ambient,
    playedAt,
  ];
}
