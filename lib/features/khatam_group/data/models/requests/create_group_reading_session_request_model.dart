import '../../../../khatam/domain/entities/reading_source.dart';
import '../../../../quran/domain/entities/position.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../verse_position_model.dart';

/// DTO request catat sesi bacaan grup (`docs/api-contract.md` §3.20.20).
class CreateGroupReadingSessionRequestModel {
  final String slotId;
  final Position start;
  final Position? end;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? requestId;
  final ReadingSource readingSource;

  const CreateGroupReadingSessionRequestModel({
    required this.slotId,
    required this.start,
    this.end,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    required this.readingSource,
  });

  factory CreateGroupReadingSessionRequestModel.fromDomain(
    CreateGroupReadingSessionParams params,
  ) {
    return CreateGroupReadingSessionRequestModel(
      slotId: params.slotId,
      start: params.start,
      end: params.end,
      startedAt: params.startedAt,
      endedAt: params.endedAt,
      durationSeconds: params.durationSeconds,
      requestId: params.requestId,
      readingSource: params.readingSource,
    );
  }

  Map<String, dynamic> toJson() {
    // Server memakai `startedAt` untuk menentukan `activityDate` sesi — hari
    // yang dihitung untuk streak dan analytics (§3.20.20). `startedAt` yang
    // jatuh setelah `endedAt` menandakan jam perangkat mundur dan akan
    // mencatat sesi di hari yang salah; lebih baik gagal di sini (test) alih-alih
    // diam-diam mengirim data yang keliru. Jam mulai dirakit lewat
    // [ReadingSessionStartTime] yang sudah menjepitnya.
    assert(
      !startedAt.isAfter(endedAt),
      'startedAt ($startedAt) tidak boleh setelah endedAt ($endedAt) — '
      'rakit lewat ReadingSessionStartTime.',
    );
    final startModel = VersePositionModel(
      page: start.page,
      surah: start.surah,
      verse: start.verse,
      juz: start.juz,
      surahNameId: start.surahNameId,
      surahNameArabic: start.surahNameArabic,
    );
    final endPosition = end;
    return {
      'slotId': slotId,
      'start': startModel.toJson(),
      if (endPosition != null)
        'end': VersePositionModel(
          page: endPosition.page,
          surah: endPosition.surah,
          verse: endPosition.verse,
          juz: endPosition.juz,
          surahNameId: endPosition.surahNameId,
          surahNameArabic: endPosition.surahNameArabic,
        ).toJson(),
      'startedAt': startedAt.toUtc().toIso8601String(),
      'endedAt': endedAt.toUtc().toIso8601String(),
      'durationSeconds': durationSeconds,
      'readingSource': readingSource.wireValue,
      if (requestId != null) 'requestId': requestId,
    };
  }
}
