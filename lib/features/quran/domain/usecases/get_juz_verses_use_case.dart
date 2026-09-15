import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/verse.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetJuzVersesUseCase extends UseCase<List<Verse>, GetJuzVersesParams> {
  final QuranRepository _repository;

  const GetJuzVersesUseCase(this._repository);

  @override
  Future<List<Verse>> processCall(GetJuzVersesParams params) {
    return _repository.getJuzVerses(
      params.juzNumber,
      recitationId: params.recitationId,
    );
  }
}

class GetJuzVersesParams extends Equatable {
  final int juzNumber;
  final int? recitationId;

  const GetJuzVersesParams({required this.juzNumber, this.recitationId});

  @override
  List<Object?> get props => [juzNumber, recitationId];
}
