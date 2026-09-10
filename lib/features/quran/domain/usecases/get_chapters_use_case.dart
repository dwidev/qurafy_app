import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/surah.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetChaptersUseCase extends UseCase<List<Surah>, NoParams> {
  final QuranRepository _repository;

  const GetChaptersUseCase(this._repository);

  @override
  Future<List<Surah>> processCall(NoParams params) {
    return _repository.getChapters();
  }
}
