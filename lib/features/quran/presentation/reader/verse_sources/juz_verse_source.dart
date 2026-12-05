import 'package:qurafy_app/core/reader/reader_verse_source.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

/// Loads all verses of a juz. Juz loading is a single fetch (no pagination).
class JuzVerseSource implements ReaderVerseSource {
  final int juzNumber;

  JuzVerseSource(this.juzNumber);

  @override
  String get title => 'Juz $juzNumber';

  @override
  ReaderEvent buildLoadEvent({required String language}) =>
      LoadJuzReaderEvent(juzNumber, language: language);

  @override
  ReaderEvent? buildLoadMoreEvent(ReaderLoaded current) => null;
}
