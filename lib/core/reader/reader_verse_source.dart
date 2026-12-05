import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

/// Decouples [QfVerseReaderShell] from the specific way verses are loaded into
/// [ReaderBloc].
///
/// Each concrete source (surah, juz, khatam schedule, group slot range, ...)
/// knows how to build the initial [ReaderEvent] and — optionally — a
/// pagination event. The shell simply forwards these events to the bloc and
/// never branches on "what am I reading".
abstract class ReaderVerseSource {
  /// Title shown in the reader app bar (used as a fallback before the bloc
  /// emits [ReaderLoaded] and as the surah name in [KhatamReaderHeaderDelegate]).
  String get title;

  /// Initial event used to populate the reader.
  ReaderEvent buildLoadEvent({required String language});

  /// Optional event to load more verses (pagination).
  ///
  /// Return `null` when the source has no pagination (e.g. juz / schedule).
  /// When non-null, the shell dispatches it once the user scrolls near the
  /// bottom of the currently loaded list.
  ReaderEvent? buildLoadMoreEvent(ReaderLoaded current);
}
