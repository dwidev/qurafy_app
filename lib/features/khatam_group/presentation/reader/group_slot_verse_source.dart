import 'package:qurafy_app/core/reader/reader_verse_source.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_slot_reader_range_use_case.dart';

class GroupSlotVerseSource implements ReaderVerseSource {
  final GetGroupSlotReaderRangeParams params;

  @override
  final String title;

  const GroupSlotVerseSource({required this.params, required this.title});

  @override
  ReaderEvent buildLoadEvent() =>
      LoadGroupSlotReaderRangeEvent(params: params, title: title);

  @override
  ReaderEvent? buildLoadMoreEvent(ReaderLoaded current) => null;
}
