import '../../../../core/data/reading_duration_parser.dart';

import '../../domain/entities/relay_slot_session_summary.dart';
import '../../../quran/domain/entities/position.dart';
import 'verse_position_model.dart';

/// DTO `RelaySlot.sessionSummary` (`docs/api-contract.md` §3.20.3).
///
/// Privasi: `lastReadPosition` ada untuk porsi siapa pun, tetapi
/// `resumePosition` **hanya** untuk porsi pemanggil (porsi orang lain mengirim
/// `null`). Parser tidak menyimpulkan apa pun — `null` tetap `null`.
class RelaySlotSessionSummaryModel extends RelaySlotSessionSummary {
  const RelaySlotSessionSummaryModel({
    required super.sessionCount,
    required super.totalDuration,
    super.lastReadPosition,
    super.resumePosition,
  });

  /// `null` bila wire mengirim `null`/bukan objek — porsi belum punya sesi.
  static RelaySlotSessionSummaryModel? tryFromJson(Object? raw) {
    if (raw is! Map) return null;

    final count = raw['sessionCount'];
    return RelaySlotSessionSummaryModel(
      sessionCount: count is int ? count : 0,
      totalDuration: readingDurationFromJson(raw['totalDuration']),
      lastReadPosition: VersePositionModel.tryFromJson(raw['lastReadPosition']),
      resumePosition: VersePositionModel.tryFromJson(raw['resumePosition']),
    );
  }

  Map<String, dynamic> toJson() {
    Map<String, dynamic>? posJson(Position? p) {
      if (p == null) return null;
      return VersePositionModel(
        page: p.page,
        surah: p.surah,
        verse: p.verse,
        juz: p.juz,
        surahNameId: p.surahNameId,
        surahNameArabic: p.surahNameArabic,
      ).toJson();
    }

    return {
      'sessionCount': sessionCount,
      'totalDuration': {
        'seconds': totalDuration.seconds,
        'minutes': totalDuration.minutes,
        'hours': totalDuration.hours,
      },
      'lastReadPosition': posJson(lastReadPosition),
      'resumePosition': posJson(resumePosition),
    };
  }
}
