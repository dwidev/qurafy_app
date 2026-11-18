import '../../../domain/entities/reading_source.dart';
import '../../../domain/repositories/khatam_repository.dart';
import '../reading_position_model.dart';
import 'reflection_request_model.dart';

class CompleteScheduleRequestModel {
  final ReadingPositionModel endPosition;
  final String endedAt;
  final int durationSeconds;
  final String? requestId;
  final ReflectionRequestModel? reflection;
  final ReadingSource readingSource;

  const CompleteScheduleRequestModel({
    required this.endPosition,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.reflection,
    required this.readingSource,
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
        surahNameId: params.endPosition.surahNameId,
        surahNameArabic: params.endPosition.surahNameArabic,
      ),
      endedAt: params.endedAt,
      durationSeconds: params.durationSeconds,
      requestId: params.requestId,
      reflection: params.reflection != null
          ? ReflectionRequestModel.fromDomain(params.reflection!)
          : null,
      readingSource: params.readingSource,
    );
  }

  /// Mengikuti kontrak `docs/api-contract.md` §3.12: klien boleh mengirim
  /// subset field endPosition (paling presisi `{page, surah, verse}`).
  /// Field bernilai `0`/kosong dilewatkan; server memvalidasi terhadap
  /// batas jadwal.
  Map<String, dynamic> toJson() {
    final endJson = <String, dynamic>{};
    if (endPosition.page != 0) endJson['page'] = endPosition.page;
    if (endPosition.surah != 0) endJson['surah'] = endPosition.surah;
    if (endPosition.verse != 0) endJson['verse'] = endPosition.verse;
    if (endPosition.juz != 0) endJson['juz'] = endPosition.juz;
    if (endPosition.surahNameId.isNotEmpty) {
      endJson['surahNameId'] = endPosition.surahNameId;
    }
    if (endPosition.surahNameArabic.isNotEmpty) {
      endJson['surahNameArabic'] = endPosition.surahNameArabic;
    }

    return {
      'endPosition': endJson,
      'endedAt': endedAt,
      'durationSeconds': durationSeconds,
      'readingSource': readingSource.wireValue,
      if (requestId != null) 'requestId': requestId,
      if (reflection != null) 'reflection': reflection!.toJson(),
    };
  }
}
