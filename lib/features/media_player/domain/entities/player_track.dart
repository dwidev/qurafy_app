import 'package:equatable/equatable.dart';

import '../../../quran/domain/entities/chapter_audio_track.dart';
import '../../../quran/domain/entities/reciter.dart';
import '../../../quran/domain/entities/surah.dart';

/// Satu track di pemutar murottal: satu surah penuh yang dibacakan satu qari.
///
/// Model ini sengaja memisahkan [duration] dari [surah] karena durasi audio
/// berasal dari backend (endpoint chapter audio), bukan dari jumlah ayat.
class PlayerTrack extends Equatable {
  final Surah surah;
  final Reciter reciter;
  final Duration duration;
  final String audioUrl;

  const PlayerTrack({
    required this.surah,
    required this.reciter,
    required this.duration,
    required this.audioUrl,
  });

  factory PlayerTrack.fromChapterAudio(
    ChapterAudioTrack track,
    Reciter reciter,
  ) {
    return PlayerTrack(
      surah: Surah(
        number: track.chapterId,
        name: track.chapterName,
        arabicName: track.chapterNameArabic,
        translation: track.chapterNameId.isNotEmpty
            ? track.chapterNameId
            : track.chapterNameEn,
        nameEn: track.chapterNameEn,
        nameId: track.chapterNameId,
        totalVerses: track.versesCount,
        revelation: track.revelationPlace,
      ),
      reciter: reciter,
      duration: track.duration,
      audioUrl: track.audioUrl,
    );
  }

  PlayerTrack copyWith({Reciter? reciter, Duration? duration}) {
    return PlayerTrack(
      surah: surah,
      reciter: reciter ?? this.reciter,
      duration: duration ?? this.duration,
      audioUrl: audioUrl,
    );
  }

  @override
  List<Object?> get props => [surah, reciter, duration, audioUrl];
}
