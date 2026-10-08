import '../entities/juz.dart';
import '../entities/quran_metadata.dart';
import '../entities/reciter.dart';
import '../entities/schedule_verses.dart';
import '../entities/surah.dart';
import '../entities/verse.dart';
import '../entities/verse_page.dart';

abstract class QuranRepository {
  Future<QuranMetadata> getMetadata();
  Future<List<Surah>> getChapters();
  Future<List<Reciter>> getRecitations({String language = 'id'});
  Future<VersePage> getChapterVerses(
    int chapterNumber, {
    required int page,
    int? recitationId,
  });
  Future<List<Verse>> getChapterVerseRange(
    int chapterNumber, {
    required int startVerse,
    required int endVerse,
    int? recitationId,
  });
  Future<List<Verse>> getJuzVerses(int juzNumber, {int? recitationId});
  Future<ScheduleVerses> getScheduleVerses(
    String scheduleId, {
    int? recitationId,
  });
  Future<List<Juz>> getJuzList();
}
