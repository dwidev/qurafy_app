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
        surahName: params.startPosition.surahName,
      ),
      startSource: params.startSource,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'startDate': startDate,
      'targetDate': targetDate,
      'startPosition': startPosition.toJson(),
      'startSource': startSource,
    };
  }
}
