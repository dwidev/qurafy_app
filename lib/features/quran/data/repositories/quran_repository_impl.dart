import 'package:injectable/injectable.dart';

import '../../../../core/data/quran_data.dart';
import '../../domain/entities/juz.dart';
import '../../domain/entities/mushaf_page.dart';
import '../../domain/entities/quran_metadata.dart';
import '../../domain/entities/reciter.dart';
import '../../domain/entities/reciter_chapter_tracks.dart';
import '../../domain/entities/schedule_verses.dart';
import '../../domain/entities/surah.dart';
import '../../domain/entities/verse.dart';
import '../../domain/entities/verse_page.dart';
import '../../domain/repositories/quran_repository.dart';
import '../../../khatam_group/domain/entities/group_relay_slot_verses.dart';
import '../datasources/reciter_chapter_tracks_local_data_source.dart';
import 'quran_repository_base.dart';

@LazySingleton(as: QuranRepository)
class QuranRepositoryImpl extends QuranRepositoryBase {
  final ReciterChapterTracksLocalDataSource _chapterTracksCache;

  const QuranRepositoryImpl(
    super.remoteDataSource,
    super.cache,
    this._chapterTracksCache,
  );

  @override
  Future<QuranMetadata> getMetadata() {
    return cached('quran:metadata', () => remoteDataSource.getMetadata());
  }

  /// Daftar surah dari remote; hanya hasil remote yang berhasil di-cache.
  ///
  /// Remote kosong atau gagal jatuh ke data lokal dan hasil fallback tidak
  /// dimasukkan ke cache supaya jaringan yang pulih tidak tertahan.
  @override
  Future<List<Surah>> getChapters() async {
    const key = 'quran:chapters';
    final hit = cache.get<List<Surah>>(key);
    if (hit != null) return hit;

    try {
      final remoteChapters = await remoteDataSource.getChapters();
      if (remoteChapters.isEmpty) return _fallbackLocalSurahs();
      cache.put(key, remoteChapters);
      return remoteChapters;
    } catch (_) {
      return _fallbackLocalSurahs();
    }
  }

  @override
  Future<List<Reciter>> getRecitations({
    String language = 'id',
    bool? hasAyahAudio,
    bool? hasChapterAudio,
  }) {
    return cached(
      'quran:recitations:$language:ayah:$hasAyahAudio:chapter:$hasChapterAudio',
      () => remoteDataSource.getRecitations(
        language: language,
        hasAyahAudio: hasAyahAudio,
        hasChapterAudio: hasChapterAudio,
      ),
    );
  }

  /// Cache lokal 3 jam per qari. Cache kedaluwarsa tetap dipakai bila server
  /// gagal dihubungi, supaya daftar track tidak hilang saat offline.
  @override
  Future<ReciterChapterTracks> getReciterChapterTracks(int recitationId) async {
    final cachedTracks = _chapterTracksCache.read(recitationId);
    if (cachedTracks != null && cachedTracks.isFresh) {
      return ReciterChapterTracks(tracks: cachedTracks.tracks);
    }

    try {
      final remoteTracks = await remoteDataSource.getReciterChapters(
        recitationId,
      );
      if (remoteTracks.isNotEmpty) {
        await _chapterTracksCache.write(recitationId, remoteTracks);
      }
      return ReciterChapterTracks(tracks: remoteTracks);
    } catch (_) {
      if (cachedTracks != null) {
        return ReciterChapterTracks(tracks: cachedTracks.tracks, isStale: true);
      }
      rethrow;
    }
  }

  @override
  Future<VersePage> getChapterVerses(
    int chapterNumber, {
    required int page,
    int? recitationId,
  }) {
    final key =
        'quran:verse:chapter:$chapterNumber:page:$page:'
        'recitation:${recitationKey(recitationId)}';
    return cached(
      key,
      () => remoteDataSource.getChapterVerses(
        chapterNumber,
        page: page,
        recitationId: recitationId,
      ),
    );
  }

  @override
  Future<List<Verse>> getJuzVerses(int juzNumber, {int? recitationId}) {
    final key =
        'quran:verse:juz:$juzNumber:recitation:${recitationKey(recitationId)}';
    return cached(
      key,
      () =>
          remoteDataSource.getJuzVerses(juzNumber, recitationId: recitationId),
    );
  }

  @override
  Future<ScheduleVerses> getScheduleVerses(
    String scheduleId, {
    int? recitationId,
  }) {
    final key =
        'quran:verse:schedule:$scheduleId:'
        'recitation:${recitationKey(recitationId)}';
    return cached(
      key,
      () => remoteDataSource.getScheduleVerses(
        scheduleId,
        recitationId: recitationId,
      ),
    );
  }

  @override
  Future<GroupRelaySlotVerses> getRelaySlotVerses(
    String groupId,
    String slotId, {
    int? recitationId,
  }) {
    final key =
        'quran:verse:relay:$groupId:$slotId:'
        'recitation:${recitationKey(recitationId)}';
    return cached(
      key,
      () => remoteDataSource.getRelaySlotVerses(
        groupId,
        slotId,
        recitationId: recitationId,
      ),
    );
  }

  @override
  Future<List<Juz>> getJuzList() async {
    return List.generate(
      30,
      (index) => Juz(id: index + 1, juzNumber: index + 1, versesCount: 0),
    );
  }

  @override
  Future<String?> getAyahAudioUrl(int recitationId, String verseKey) {
    return remoteDataSource.getAyahAudioUrl(recitationId, verseKey);
  }

  @override
  Future<MushafPage> getMushafPage(int page, {int? recitationId}) {
    return cached(
      mushafPageKey(page, recitationId: recitationId),
      () => remoteDataSource.getMushafPage(page, recitationId: recitationId),
    );
  }

  /// Data surah lokal yang dipakai saat remote kosong atau gagal.
  List<Surah> _fallbackLocalSurahs() {
    return quranSurahs
        .map(
          (m) => Surah(
            number: m.number,
            name: m.name,
            arabicName: m.arabicName,
            translation: m.translation,
            totalVerses: m.totalVerses,
            revelation: m.revelation,
          ),
        )
        .toList();
  }
}
