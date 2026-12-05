import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/quran/domain/entities/schedule_verses.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse.dart';
import 'package:qurafy_app/features/quran/domain/entities/verse_page.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_chapter_verses_use_case.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_juz_verses_use_case.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_schedule_verses_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_relay_slot_verses_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_bloc.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/reader/reader_state.dart';

class MockGetChapterVersesUseCase extends Mock
    implements GetChapterVersesUseCase {}

class MockGetJuzVersesUseCase extends Mock implements GetJuzVersesUseCase {}

class MockGetScheduleVersesUseCase extends Mock
    implements GetScheduleVersesUseCase {}

class MockGetGroupRelaySlotVersesUseCase extends Mock
    implements GetGroupRelaySlotVersesUseCase {}

void main() {
  late MockGetChapterVersesUseCase mockGetChapterVerses;
  late MockGetJuzVersesUseCase mockGetJuzVerses;
  late MockGetScheduleVersesUseCase mockGetScheduleVerses;
  late MockGetGroupRelaySlotVersesUseCase mockGetGroupRelaySlotVerses;
  late ReaderBloc readerBloc;

  setUpAll(() {
    registerFallbackValue(
      const GetChapterVersesParams(chapterNumber: 1, page: 1),
    );
    registerFallbackValue(const GetJuzVersesParams(juzNumber: 1));
    registerFallbackValue(const GetScheduleVersesParams(scheduleId: 'sch-1'));
    registerFallbackValue(
      const GetGroupRelaySlotVersesParams(groupId: 'g-1', slotId: 's-1'),
    );
  });

  setUp(() {
    mockGetChapterVerses = MockGetChapterVersesUseCase();
    mockGetJuzVerses = MockGetJuzVersesUseCase();
    mockGetScheduleVerses = MockGetScheduleVersesUseCase();
    mockGetGroupRelaySlotVerses = MockGetGroupRelaySlotVersesUseCase();
    readerBloc = ReaderBloc(
      mockGetChapterVerses,
      mockGetJuzVerses,
      mockGetScheduleVerses,
      mockGetGroupRelaySlotVerses,
    );
  });

  tearDown(() {
    readerBloc.close();
  });

  const testVerses = [
    Verse(
      id: 1,
      verseNumber: 1,
      verseKey: '1:1',
      textUthmani: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      pageNumber: 1,
      juzNumber: 1,
      translations: [
        TranslationItem(
          id: 1,
          resourceId: 33,
          text: 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
        ),
      ],
    ),
  ];

  const testVersePage = VersePage(
    verses: testVerses,
    currentPage: 1,
    totalPages: 1,
  );

  const testNextVerse = NextVerse(
    page: 1,
    surah: 1,
    verse: 2,
    juz: 1,
    surahName: 'Al-Fatihah',
    textUthmani: 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ',
    translation: 'Segala puji bagi Allah, Tuhan seluruh alam.',
  );

  const testScheduleVerses = ScheduleVerses(
    scheduleId: 'sch-1',
    totalVerses: 1,
    verses: testVerses,
    nextVerse: testNextVerse,
  );

  group('ReaderBloc', () {
    test('initial state is ReaderInitial', () {
      expect(readerBloc.state, const ReaderInitial());
    });

    blocTest<ReaderBloc, ReaderState>(
      'emits [ReaderLoading, ReaderLoaded] when LoadSurahReaderEvent succeeds',
      build: () {
        when(() => mockGetChapterVerses(any()))
            .thenAnswer((_) async => const Right(testVersePage));
        return readerBloc;
      },
      act: (bloc) => bloc.add(
        const LoadSurahReaderEvent(
          chapterNumber: 1,
          surahName: 'Al-Fatihah',
          language: 'id',
        ),
      ),
      expect: () => [
        const ReaderLoading(),
        const ReaderLoaded(
          verses: testVerses,
          title: 'Al-Fatihah',
          hasNextPage: false,
        ),
      ],
    );

    blocTest<ReaderBloc, ReaderState>(
      'emits [ReaderLoading, ReaderLoaded] with khatam mode and nextVerse when LoadScheduleReaderEvent succeeds',
      build: () {
        when(() => mockGetScheduleVerses(any()))
            .thenAnswer((_) async => const Right(testScheduleVerses));
        return readerBloc;
      },
      act: (bloc) => bloc.add(
        const LoadScheduleReaderEvent(
          scheduleId: 'sch-1',
          title: 'Al-Baqarah 1 → 10',
          language: 'id',
        ),
      ),
      expect: () => [
        const ReaderLoading(),
        const ReaderLoaded(
          verses: testVerses,
          title: 'Al-Baqarah 1 → 10',
          isKhatamMode: true,
          isFocusMode: true,
          nextVerse: testNextVerse,
        ),
      ],
    );

    blocTest<ReaderBloc, ReaderState>(
      'emits [ReaderLoading, ReaderError] on failure',
      build: () {
        when(() => mockGetChapterVerses(any())).thenAnswer(
          (_) async =>
              const Left(ServerFailure(message: 'Ayat tidak ditemukan')),
        );
        return readerBloc;
      },
      act: (bloc) => bloc.add(
        const LoadSurahReaderEvent(
          chapterNumber: 1,
          surahName: 'Al-Fatihah',
          language: 'id',
        ),
      ),
      expect: () => [
        const ReaderLoading(),
        const ReaderError('Ayat tidak ditemukan'),
      ],
    );
  });
}
