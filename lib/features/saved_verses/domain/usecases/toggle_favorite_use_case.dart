import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/saved_verse.dart';
import '../repositories/saved_verses_repository.dart';

class ToggleFavoriteParams extends Equatable {
  final int surahNumber;
  final int verseNumber;

  const ToggleFavoriteParams({
    required this.surahNumber,
    required this.verseNumber,
  });

  @override
  List<Object?> get props => [surahNumber, verseNumber];
}

@lazySingleton
class ToggleFavoriteUseCase
    extends UseCase<ToggleFavoriteResult, ToggleFavoriteParams> {
  final SavedVersesRepository _repository;

  ToggleFavoriteUseCase(this._repository);

  @override
  Future<ToggleFavoriteResult> processCall(ToggleFavoriteParams params) {
    return _repository.addFavorite(
      surahNumber: params.surahNumber,
      verseNumber: params.verseNumber,
    );
  }
}
