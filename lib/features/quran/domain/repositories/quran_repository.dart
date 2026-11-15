import '../entities/juz.dart';
import '../entities/mushaf_page.dart';
import '../entities/reciter_chapter_tracks.dart';
import '../entities/quran_metadata.dart';
import '../entities/reciter.dart';
import '../entities/schedule_verses.dart';
import '../entities/surah.dart';
import '../entities/verse.dart';
import '../entities/verse_page.dart';
import '../../../khatam_group/domain/entities/group_relay_slot_verses.dart';

abstract class QuranRepository {
  Future<QuranMetadata> getMetadata();
  Future<List<Surah>> getChapters();
  Future<List<Reciter>> getRecitations({
    String language = 'id',
    bool? hasAyahAudio,
    bool? hasChapterAudio,
  });
  Future<ReciterChapterTracks> getReciterChapterTracks(int recitationId);
  Future<VersePage> getChapterVerses(
    int chapterNumber, {
    required int page,
    int? recitationId,
  });
  Future<List<Verse>> getJuzVerses(int juzNumber, {int? recitationId});
  Future<ScheduleVerses> getScheduleVerses(
    String scheduleId, {
    int? recitationId,
  });
  Future<GroupRelaySlotVerses> getRelaySlotVerses(
    String groupId,
    String slotId, {
    int? recitationId,
  });
  Future<List<Juz>> getJuzList();
  Future<MushafPage> getMushafPage(int page, {int? recitationId});

  /// Halaman mushaf yang sudah ada di cache, tanpa request jaringan.
  ///
  /// `null` berarti halaman belum pernah dimuat atau entry-nya sudah basi.
  MushafPage? peekMushafPage(int page, {int? recitationId});

  /// URL audio satu ayat untuk qari tertentu (`null` bila tidak tersedia).
  Future<String?> getAyahAudioUrl(int recitationId, String verseKey);
}
