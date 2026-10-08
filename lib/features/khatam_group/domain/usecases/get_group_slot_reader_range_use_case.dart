import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../quran/domain/entities/verse.dart';
import '../../../quran/domain/repositories/quran_repository.dart';
import '../entities/verse_position.dart';

@injectable
class GetGroupSlotReaderRangeUseCase
    extends UseCase<List<Verse>, GetGroupSlotReaderRangeParams> {
  final QuranRepository _quranRepository;

  const GetGroupSlotReaderRangeUseCase(this._quranRepository);

  @override
  Future<List<Verse>> processCall(GetGroupSlotReaderRangeParams params) async {
    if (params.start.surah != params.end.surah) {
      throw UnimplementedError('Cross-surah slot range is not supported yet');
    }

    return _quranRepository.getChapterVerseRange(
      params.start.surah,
      startVerse: params.start.verse,
      endVerse: params.end.verse,
      recitationId: params.recitationId,
    );
  }
}

class GetGroupSlotReaderRangeParams extends Equatable {
  final VersePosition start;
  final VersePosition end;
  final int? recitationId;

  const GetGroupSlotReaderRangeParams({
    required this.start,
    required this.end,
    this.recitationId,
  });

  @override
  List<Object?> get props => [start, end, recitationId];
}
