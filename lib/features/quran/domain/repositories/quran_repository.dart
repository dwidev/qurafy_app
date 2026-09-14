import '../entities/juz.dart';
import '../entities/quran_metadata.dart';
import '../entities/schedule_verses.dart';
import '../entities/surah.dart';
import '../entities/verse.dart';
import '../entities/verse_page.dart';

abstract class QuranRepository {
  Future<QuranMetadata> getMetadata();
  Future<List<Surah>> getChapters();
  Future<VersePage> getChapterVerses(int chapterNumber, {required int page});
  Future<List<Verse>> getJuzVerses(int juzNumber);
  Future<ScheduleVerses> getScheduleVerses(String scheduleId);
  Future<List<Juz>> getJuzList();
}
