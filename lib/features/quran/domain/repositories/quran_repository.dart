import '../entities/juz.dart';
import '../entities/quran_metadata.dart';
import '../entities/schedule_verses.dart';
import '../entities/surah.dart';
import '../entities/verse.dart';

abstract class QuranRepository {
  Future<QuranMetadata> getMetadata();
  Future<List<Surah>> getChapters();
  Future<List<Verse>> getChapterVerses(int chapterNumber);
  Future<List<Verse>> getJuzVerses(int juzNumber);
  Future<ScheduleVerses> getScheduleVerses(String scheduleId);
  Future<List<Juz>> getJuzList();
}
