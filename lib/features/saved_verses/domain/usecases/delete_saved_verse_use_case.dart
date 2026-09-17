import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/saved_verses_repository.dart';

class DeleteSavedVerseParams extends Equatable {
  final String id;

  const DeleteSavedVerseParams(this.id);

  @override
  List<Object?> get props => [id];
}

@lazySingleton
class DeleteSavedVerseUseCase extends UseCase<void, DeleteSavedVerseParams> {
  final SavedVersesRepository _repository;

  DeleteSavedVerseUseCase(this._repository);

  @override
  Future<void> processCall(DeleteSavedVerseParams params) {
    return _repository.deleteSavedVerse(params.id);
  }
}
