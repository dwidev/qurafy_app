import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/verse.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetChapterVersesUseCase extends UseCase<List<Verse>, int> {
  final QuranRepository _repository;

  const GetChapterVersesUseCase(this._repository);

  @override
  Future<List<Verse>> processCall(int chapterNumber) {
    return _repository.getChapterVerses(chapterNumber);
  }
}
