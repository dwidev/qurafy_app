import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/verse_page.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetChapterVersesUseCase
    extends UseCase<VersePage, GetChapterVersesParams> {
  final QuranRepository _repository;

  const GetChapterVersesUseCase(this._repository);

  @override
  Future<VersePage> processCall(GetChapterVersesParams params) {
    return _repository.getChapterVerses(
      params.chapterNumber,
      page: params.page,
      recitationId: params.recitationId,
    );
  }
}

class GetChapterVersesParams extends Equatable {
  final int chapterNumber;
  final int page;
  final int? recitationId;

  const GetChapterVersesParams({
    required this.chapterNumber,
    required this.page,
    this.recitationId,
  });

  @override
  List<Object?> get props => [chapterNumber, page, recitationId];
}
