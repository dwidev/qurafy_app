import '../../../domain/entities/verse_position.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../verse_position_model.dart';

/// DTO request catat sesi bacaan grup (`docs/api-contract.md` §3.20.20).
class CreateGroupReadingSessionRequestModel {
  final String slotId;
  final VersePosition start;
  final VersePosition? end;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? requestId;

  const CreateGroupReadingSessionRequestModel({
    required this.slotId,
    required this.start,
    this.end,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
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
    );
  }

  Map<String, dynamic> toJson() {
    final startModel = VersePositionModel(
      surah: start.surah,
      verse: start.verse,
      surahNameId: start.surahNameId,
      surahNameArabic: start.surahNameArabic,
      juz: start.juz,
      page: start.page,
    );
    final endPosition = end;
    return {
      'slotId': slotId,
      'start': startModel.toJson(),
      if (endPosition != null)
        'end': VersePositionModel(
          surah: endPosition.surah,
          verse: endPosition.verse,
          surahNameId: endPosition.surahNameId,
          surahNameArabic: endPosition.surahNameArabic,
          juz: endPosition.juz,
          page: endPosition.page,
        ).toJson(),
      'startedAt': startedAt.toUtc().toIso8601String(),
      'endedAt': endedAt.toUtc().toIso8601String(),
      'durationSeconds': durationSeconds,
      if (requestId != null) 'requestId': requestId,
    };
  }
}
