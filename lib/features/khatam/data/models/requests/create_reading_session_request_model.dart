import '../../../domain/entities/reading_source.dart';
import '../../../domain/repositories/khatam_repository.dart';
import '../reading_position_model.dart';

class CreateReadingSessionRequestModel {
  final ReadingPositionModel startPosition;
  final ReadingPositionModel endPosition;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? requestId;
  final ReadingSource readingSource;

  const CreateReadingSessionRequestModel({
    required this.startPosition,
    required this.endPosition,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    required this.readingSource,
  });

  factory CreateReadingSessionRequestModel.fromDomain(
    CreateReadingSessionParams params,
  ) {
    return CreateReadingSessionRequestModel(
      startPosition: ReadingPositionModel(
        page: params.startPosition.page,
        surah: params.startPosition.surah,
        verse: params.startPosition.verse,
        juz: params.startPosition.juz,
        surahNameId: params.startPosition.surahNameId,
        surahNameArabic: params.startPosition.surahNameArabic,
      ),
      endPosition: ReadingPositionModel(
        page: params.endPosition.page,
        surah: params.endPosition.surah,
        verse: params.endPosition.verse,
        juz: params.endPosition.juz,
        surahNameId: params.endPosition.surahNameId,
        surahNameArabic: params.endPosition.surahNameArabic,
      ),
      startedAt: params.startedAt,
      endedAt: params.endedAt,
      durationSeconds: params.durationSeconds,
      requestId: params.requestId,
      readingSource: params.readingSource,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startPosition': startPosition.toJson(),
      'endPosition': endPosition.toJson(),
      'startedAt': startedAt.toUtc().toIso8601String(),
      'endedAt': endedAt.toUtc().toIso8601String(),
      'durationSeconds': durationSeconds,
      'readingSource': readingSource.wireValue,
      if (requestId != null) 'requestId': requestId,
    };
  }
}
