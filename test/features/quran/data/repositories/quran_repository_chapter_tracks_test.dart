import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/services/quran_cache_manager.dart';
import 'package:qurafy_app/features/quran/data/datasources/quran_remote_data_source.dart';
import 'package:qurafy_app/features/quran/data/datasources/reciter_chapter_tracks_local_data_source.dart';
import 'package:qurafy_app/features/quran/data/models/chapter_audio_track_model.dart';
import 'package:qurafy_app/features/quran/data/repositories/quran_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRemoteDataSource extends Mock implements QuranRemoteDataSource {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const track = ChapterAudioTrackModel(
    recitationId: 7,
    reciterName: 'Mishari Rashid al-Afasy',
    chapterId: 1,
    chapterName: 'Al-Fatihah',
    chapterNameArabic: 'الفاتحة',
    chapterNameEn: 'The Opening',
    chapterNameId: 'Pembukaan',
    revelationPlace: 'makkah',
    versesCount: 7,
    audioUrl: 'https://example.com/001.mp3',
    durationMs: 35000,
  );

  late _MockRemoteDataSource remote;
  late ReciterChapterTracksLocalDataSource local;
  late QuranRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    remote = _MockRemoteDataSource();
    local = ReciterChapterTracksLocalDataSource(
      await SharedPreferences.getInstance(),
    );
    repository = QuranRepositoryImpl(remote, QuranCacheManager(), local);
  });

  test('cache segar dipakai tanpa memanggil server', () async {
    await local.write(7, const [track]);

    final result = await repository.getReciterChapterTracks(7);

    expect(result.tracks.single.chapterId, 1);
    expect(result.isStale, isFalse);
    verifyNever(() => remote.getReciterChapters(any()));
  });

  test('cache basi dipakai sebagai fallback saat server gagal', () async {
    await local.write(7, const [
      track,
    ], now: DateTime.now().subtract(const Duration(hours: 4)));
    when(() => remote.getReciterChapters(7)).thenThrow(Exception('offline'));

    final result = await repository.getReciterChapterTracks(7);

    expect(result.tracks.single.chapterId, 1);
    expect(result.isStale, isTrue);
  });
}
