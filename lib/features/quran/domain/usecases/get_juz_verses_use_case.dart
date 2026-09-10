import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/verse.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetJuzVersesUseCase extends UseCase<List<Verse>, int> {
  final QuranRepository _repository;

  const GetJuzVersesUseCase(this._repository);

  @override
  Future<List<Verse>> processCall(int juzNumber) {
    return _repository.getJuzVerses(juzNumber);
  }
}
