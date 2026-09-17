import '../../../domain/usecases/toggle_favorite_use_case.dart';

class ToggleFavoriteRequestModel {
  final int surahNumber;
  final int verseNumber;

  const ToggleFavoriteRequestModel({
    required this.surahNumber,
    required this.verseNumber,
  });

  factory ToggleFavoriteRequestModel.fromDomain(ToggleFavoriteParams params) {
    return ToggleFavoriteRequestModel(
      surahNumber: params.surahNumber,
      verseNumber: params.verseNumber,
    );
  }

  Map<String, dynamic> toJson() => {
    'surahNumber': surahNumber,
    'verseNumber': verseNumber,
  };
}
