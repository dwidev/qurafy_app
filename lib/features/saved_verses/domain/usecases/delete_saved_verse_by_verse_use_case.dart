import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/saved_verse.dart';
import '../repositories/saved_verses_repository.dart';

class DeleteSavedVerseByVerseParams extends Equatable {
  final int surahNumber;
  final int verseNumber;
  final SavedVerseType? type;

  const DeleteSavedVerseByVerseParams({
    required this.surahNumber,
    required this.verseNumber,
    this.type,
  });

  @override
  List<Object?> get props => [surahNumber, verseNumber, type];
}

@lazySingleton
class DeleteSavedVerseByVerseUseCase
    extends UseCase<void, DeleteSavedVerseByVerseParams> {
  final SavedVersesRepository _repository;

  DeleteSavedVerseByVerseUseCase(this._repository);

  @override
  Future<void> processCall(DeleteSavedVerseByVerseParams params) {
    return _repository.deleteSavedVerseByVerse(
      surahNumber: params.surahNumber,
      verseNumber: params.verseNumber,
      type: params.type,
    );
  }
}
