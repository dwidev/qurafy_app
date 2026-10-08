import '../../../domain/repositories/khatam_repository.dart';
import '../reading_position_model.dart';

class CreatePlanRequestModel {
  final String name;
  final String startDate;
  final String targetDate;
  final ReadingPositionModel startPosition;
  final String startSource;

  const CreatePlanRequestModel({
    required this.name,
    required this.startDate,
    required this.targetDate,
    required this.startPosition,
    this.startSource = 'manual',
  });

  factory CreatePlanRequestModel.fromDomain(CreatePlanParams params) {
    return CreatePlanRequestModel(
      name: params.name,
      startDate: params.startDate,
      targetDate: params.targetDate,
      startPosition: ReadingPositionModel(
        page: params.startPosition.page,
        surah: params.startPosition.surah,
        verse: params.startPosition.verse,
        juz: params.startPosition.juz,
        surahNameId: params.startPosition.surahNameId,
        surahNameArabic: params.startPosition.surahNameArabic,
      ),
      startSource: params.startSource,
    );
  }

  /// Mengikuti kontrak `docs/api-contract.md` §3.2: klien boleh mengirim
  /// subset field startPosition (`{page}` | `{juz}` | `{surah, verse}`).
  /// Field bernilai `0`/kosong dilewatkan agar server menurunkan mode mulai
  /// yang tepat.
  Map<String, dynamic> toJson() {
    final startJson = <String, dynamic>{};
    if (startPosition.page != 0) startJson['page'] = startPosition.page;
    if (startPosition.surah != 0) startJson['surah'] = startPosition.surah;
    if (startPosition.verse != 0) startJson['verse'] = startPosition.verse;
    if (startPosition.juz != 0) startJson['juz'] = startPosition.juz;
    if (startPosition.surahNameId.isNotEmpty) {
      startJson['surahNameId'] = startPosition.surahNameId;
    }
    if (startPosition.surahNameArabic.isNotEmpty) {
      startJson['surahNameArabic'] = startPosition.surahNameArabic;
    }

    return {
      'name': name,
      'startDate': startDate,
      'targetDate': targetDate,
      'startPosition': startJson,
      'startSource': startSource,
    };
  }
}
