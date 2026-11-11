import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/quran/data/datasources/reciter_chapter_tracks_local_data_source.dart';
import 'package:qurafy_app/features/quran/data/models/chapter_audio_track_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  late ReciterChapterTracksLocalDataSource dataSource;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    dataSource = ReciterChapterTracksLocalDataSource(preferences);
  });

  test('entry yang baru ditulis masih segar', () async {
    final now = DateTime(2026, 1, 1, 8);
    await dataSource.write(7, const [track], now: now);

    final cached = dataSource.read(7, now: now.add(const Duration(hours: 2)));

    expect(cached, isNotNull);
    expect(cached!.isFresh, isTrue);
    expect(cached.tracks.single.chapterId, 1);
    expect(cached.tracks.single.durationMs, 35000);
  });

  test('entry basi tetap dikembalikan dengan isFresh false', () async {
    final now = DateTime(2026, 1, 1, 8);
    await dataSource.write(7, const [track], now: now);

    final cached = dataSource.read(7, now: now.add(const Duration(hours: 4)));

    expect(cached, isNotNull);
    expect(cached!.isFresh, isFalse);
    expect(cached.tracks, isNotEmpty);
  });

  test('cache terpisah per recitationId', () async {
    await dataSource.write(7, const [track]);

    expect(dataSource.read(1), isNull);
  });
}
