import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/saved_verse.dart';
import '../repositories/saved_verses_repository.dart';

class GetSurahSavedStatusParams extends Equatable {
  final int surahNumber;

  const GetSurahSavedStatusParams(this.surahNumber);

  @override
  List<Object?> get props => [surahNumber];
}

@lazySingleton
class GetSurahSavedStatusUseCase
    extends UseCase<SurahSavedStatus, GetSurahSavedStatusParams> {
  final SavedVersesRepository _repository;

  GetSurahSavedStatusUseCase(this._repository);

  @override
  Future<SurahSavedStatus> processCall(GetSurahSavedStatusParams params) {
    return _repository.getSurahSavedStatus(params.surahNumber);
  }
}
