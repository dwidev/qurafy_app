import 'package:qurafy_app/core/reader/reader_verse_source.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

/// Loads a full surah with pagination support.
class SurahVerseSource implements ReaderVerseSource {
  final int chapterNumber;
  final String surahName;
  final int? recitationId;

  SurahVerseSource(this.chapterNumber, this.surahName, {this.recitationId});

  @override
  String get title => surahName;

  @override
  ReaderEvent buildLoadEvent({required String language}) =>
      LoadSurahReaderEvent(
        chapterNumber: chapterNumber,
        surahName: surahName,
        recitationId: recitationId,
        language: language,
      );

  @override
  ReaderEvent? buildLoadMoreEvent(ReaderLoaded current) =>
      const LoadMoreSurahReaderEvent();
}
