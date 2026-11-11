import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reciter_chapter_tracks.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetReciterChapterTracksUseCase
    extends UseCase<ReciterChapterTracks, int> {
  final QuranRepository _repository;

  const GetReciterChapterTracksUseCase(this._repository);

  @override
  Future<ReciterChapterTracks> processCall(int recitationId) {
    return _repository.getReciterChapterTracks(recitationId);
  }
}
