import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/saved_verse.dart';
import '../repositories/saved_verses_repository.dart';

class UpdateBookmarkNoteParams extends Equatable {
  final String id;
  final String note;

  const UpdateBookmarkNoteParams({required this.id, required this.note});

  @override
  List<Object?> get props => [id, note];
}

@lazySingleton
class UpdateBookmarkNoteUseCase
    extends UseCase<SavedVerse, UpdateBookmarkNoteParams> {
  final SavedVersesRepository _repository;

  UpdateBookmarkNoteUseCase(this._repository);

  @override
  Future<SavedVerse> processCall(UpdateBookmarkNoteParams params) {
    return _repository.updateBookmarkNote(id: params.id, note: params.note);
  }
}
