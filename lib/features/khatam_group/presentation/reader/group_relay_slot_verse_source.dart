import 'package:qurafy_app/core/reader/reader_verse_source.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slot_verses_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

class GroupRelaySlotVerseSource implements ReaderVerseSource {
  final GetGroupRelaySlotVersesParams params;

  @override
  final String title;

  const GroupRelaySlotVerseSource({required this.params, required this.title});

  @override
  ReaderEvent buildLoadEvent({required String language}) =>
      LoadGroupRelaySlotVersesEvent(
        params: params,
        title: title,
        language: language,
      );

  @override
  ReaderEvent? buildLoadMoreEvent(ReaderLoaded current) => null;
}
