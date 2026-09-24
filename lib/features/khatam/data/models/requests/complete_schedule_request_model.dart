import '../../../domain/repositories/khatam_repository.dart';
import '../reading_position_model.dart';
import 'reflection_request_model.dart';

class CompleteScheduleRequestModel {
  final ReadingPositionModel endPosition;
  final String endedAt;
  final int durationSeconds;
  final String? requestId;
  final ReflectionRequestModel? reflection;

  const CompleteScheduleRequestModel({
    required this.endPosition,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.reflection,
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
      reflection: params.reflection != null
          ? ReflectionRequestModel.fromDomain(params.reflection!)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'endPosition': endPosition.toJson(),
      'endedAt': endedAt,
      'durationSeconds': durationSeconds,
      if (requestId != null) 'requestId': requestId,
      if (reflection != null) 'reflection': reflection!.toJson(),
    };
  }
}
