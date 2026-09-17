import '../../../domain/usecases/create_bookmark_use_case.dart';

class CreateBookmarkRequestModel {
  final int surahNumber;
  final int verseNumber;
  final String note;

  const CreateBookmarkRequestModel({
    required this.surahNumber,
    required this.verseNumber,
    required this.note,
  });

  factory CreateBookmarkRequestModel.fromDomain(CreateBookmarkParams params) {
    return CreateBookmarkRequestModel(
      surahNumber: params.surahNumber,
      verseNumber: params.verseNumber,
      note: params.note,
    );
  }

  Map<String, dynamic> toJson() => {
    'surahNumber': surahNumber,
    'verseNumber': verseNumber,
    'note': note,
  };
}
