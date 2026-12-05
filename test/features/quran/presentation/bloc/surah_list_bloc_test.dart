import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/quran/domain/entities/juz.dart';
import 'package:qurafy_app/features/quran/domain/entities/surah.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_chapters_use_case.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_juz_list_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/surah_list/surah_list_bloc.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/surah_list/surah_list_event.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/surah_list/surah_list_state.dart';

class MockGetChaptersUseCase extends Mock implements GetChaptersUseCase {}

class MockGetJuzListUseCase extends Mock implements GetJuzListUseCase {}

void main() {
  late MockGetChaptersUseCase mockGetChapters;
  late MockGetJuzListUseCase mockGetJuzList;
  late SurahListBloc surahListBloc;

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockGetChapters = MockGetChaptersUseCase();
    mockGetJuzList = MockGetJuzListUseCase();
    when(() => mockGetJuzList(any())).thenAnswer(
      (_) async => const Right([Juz(id: 1, juzNumber: 1, versesCount: 148)]),
    );
    surahListBloc = SurahListBloc(mockGetChapters, mockGetJuzList);
  });

  tearDown(() {
    surahListBloc.close();
  });

  const testSurahs = [
    Surah(
      number: 1,
      name: 'Al-Fatihah',
      arabicName: 'الفاتحة',
      translation: 'Pembukaan',
      totalVerses: 7,
      revelation: 'makkah',
    ),
    Surah(
      number: 2,
      name: 'Al-Baqarah',
      arabicName: 'البقرة',
      translation: 'Sapi Betina',
      totalVerses: 286,
      revelation: 'madinah',
    ),
  ];

  const testJuzList = [Juz(id: 1, juzNumber: 1, versesCount: 148)];

  group('SurahListBloc', () {
    test('initial state is SurahListInitial', () {
      expect(surahListBloc.state, const SurahListInitial());
    });

    blocTest<SurahListBloc, SurahListState>(
      'emits [SurahListLoading, SurahListLoaded] on successful load',
      build: () {
        when(() => mockGetChapters(any()))
            .thenAnswer((_) async => const Right(testSurahs));
        return surahListBloc;
      },
      act: (bloc) => bloc.add(const LoadSurahListEvent(language: 'id')),
      expect: () => [
        const SurahListLoading(),
        const SurahListLoaded(
          allSurahs: testSurahs,
          filteredSurahs: testSurahs,
          juzList: testJuzList,
        ),
      ],
    );

    blocTest<SurahListBloc, SurahListState>(
      'emits [SurahListLoading, SurahListError] on failure',
      build: () {
        when(() => mockGetChapters(any())).thenAnswer(
          (_) async => const Left(ServerFailure(message: 'Gagal memuat surah')),
        );
        return surahListBloc;
      },
      act: (bloc) => bloc.add(const LoadSurahListEvent(language: 'id')),
      expect: () => [
        const SurahListLoading(),
        const SurahListError('Gagal memuat surah'),
      ],
    );

    blocTest<SurahListBloc, SurahListState>(
      'filters surah list by search query',
      seed: () => const SurahListLoaded(
        allSurahs: testSurahs,
        filteredSurahs: testSurahs,
        juzList: testJuzList,
      ),
      build: () => surahListBloc,
      act: (bloc) => bloc.add(const SearchSurahEvent('Baqarah')),
      expect: () => [
        SurahListLoaded(
          allSurahs: testSurahs,
          filteredSurahs: [testSurahs[1]],
          juzList: testJuzList,
          searchQuery: 'Baqarah',
        ),
      ],
    );
  });
}
