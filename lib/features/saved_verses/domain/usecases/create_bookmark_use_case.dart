import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/saved_verse.dart';
import '../repositories/saved_verses_repository.dart';

class CreateBookmarkParams extends Equatable {
  final int surahNumber;
  final int verseNumber;
  final String note;

  const CreateBookmarkParams({
    required this.surahNumber,
    required this.verseNumber,
    required this.note,
  });

  @override
  List<Object?> get props => [surahNumber, verseNumber, note];
}

@lazySingleton
class CreateBookmarkUseCase extends UseCase<SavedVerse, CreateBookmarkParams> {
  final SavedVersesRepository _repository;

  CreateBookmarkUseCase(this._repository);

  @override
  Future<SavedVerse> processCall(CreateBookmarkParams params) {
    return _repository.createBookmark(
      surahNumber: params.surahNumber,
      verseNumber: params.verseNumber,
      note: params.note,
    );
  }
}
