import '../../../domain/repositories/khatam_repository.dart';
import '../reading_position_model.dart';

class CompleteScheduleRequestModel {
  final ReadingPositionModel endPosition;
  final String endedAt;
  final int durationSeconds;
  final String? requestId;

  const CompleteScheduleRequestModel({
    required this.endPosition,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
  });

  factory CompleteScheduleRequestModel.fromDomain(
    CompleteScheduleParams params,
  ) {
    return CompleteScheduleRequestModel(
      endPosition: ReadingPositionModel(
        page: params.endPosition.page,
        surah: params.endPosition.surah,
        verse: params.endPosition.verse,
        juz: params.endPosition.juz,
        surahName: params.endPosition.surahName,
      ),
      endedAt: params.endedAt,
      durationSeconds: params.durationSeconds,
      requestId: params.requestId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'endPosition': endPosition.toJson(),
      'endedAt': endedAt,
      'durationSeconds': durationSeconds,
      if (requestId != null) 'requestId': requestId,
    };
  }
}
