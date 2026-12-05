import 'package:qurafy_app/core/reader/reader_verse_source.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

/// Loads the verses attached to an individual khatam schedule.
///
/// Schedule loading is a single fetch (no pagination). The shell itself is
/// agnostic to whether this schedule belongs to an individual plan or a group
/// slot — that distinction lives in the host page's [ReaderSavePolicy].
class ScheduleVerseSource implements ReaderVerseSource {
  final String scheduleId;
  final String _title;

  /// Qari yang dipakai untuk audio ayat. `null` berarti audio tidak diminta.
  final int? recitationId;

  ScheduleVerseSource(this.scheduleId, String title, {this.recitationId})
    : _title = title;

  @override
  String get title => _title;

  @override
  ReaderEvent buildLoadEvent({required String language}) =>
      LoadScheduleReaderEvent(
        scheduleId: scheduleId,
        title: _title,
        recitationId: recitationId,
        language: language,
      );

  @override
  ReaderEvent? buildLoadMoreEvent(ReaderLoaded current) => null;
}
