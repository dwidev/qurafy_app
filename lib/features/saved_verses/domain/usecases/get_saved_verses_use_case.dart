import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/saved_verse.dart';
import '../entities/saved_verses_pagination.dart';
import '../repositories/saved_verses_repository.dart';

class GetSavedVersesParams extends Equatable {
  final SavedVerseType? type;
  final int page;
  final int limit;

  const GetSavedVersesParams({this.type, this.page = 1, this.limit = 20});

  @override
  List<Object?> get props => [type, page, limit];
}

@lazySingleton
class GetSavedVersesUseCase
    extends UseCase<SavedVersesPagination, GetSavedVersesParams> {
  final SavedVersesRepository _repository;

  GetSavedVersesUseCase(this._repository);

  @override
  Future<SavedVersesPagination> processCall(GetSavedVersesParams params) {
    return _repository.getSavedVerses(
      type: params.type,
      page: params.page,
      limit: params.limit,
    );
  }
}
