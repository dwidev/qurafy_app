import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/mushaf/mushaf_page_state.dart';

class MockGetMushafPageUseCase extends Mock implements GetMushafPageUseCase {}

void main() {
  late MockGetMushafPageUseCase mockUseCase;

  setUpAll(() {
    registerFallbackValue(const GetMushafPageParams(page: 1));
  });

  setUp(() {
    mockUseCase = MockGetMushafPageUseCase();
  });

  const tPage1 = MushafPage(
    pageNumber: 1,
    totalPages: 604,
    juzNumber: 1,
    surahsOnPage: [],
    lines: [],
  );

  const tPage3 = MushafPage(
    pageNumber: 3,
    totalPages: 604,
    juzNumber: 1,
    surahsOnPage: [],
    lines: [],
  );

  const tPage2 = MushafPage(
    pageNumber: 2,
    totalPages: 604,
    juzNumber: 1,
    surahsOnPage: [],
    lines: [],
  );

  const tPage4 = MushafPage(
    pageNumber: 4,
    totalPages: 604,
    juzNumber: 1,
    surahsOnPage: [],
    lines: [],
  );

  blocTest<MushafPageCubit, MushafPageState>(
    'emits [MushafPageLoading, MushafPageLoaded] and preloads adjacent pages',
    build: () {
      when(() => mockUseCase(const GetMushafPageParams(page: 3)))
          .thenAnswer((_) async => const Right(tPage3));
      when(() => mockUseCase(const GetMushafPageParams(page: 2)))
          .thenAnswer((_) async => const Right(tPage2));
      when(() => mockUseCase(const GetMushafPageParams(page: 4)))
          .thenAnswer((_) async => const Right(tPage4));
      return MushafPageCubit(mockUseCase);
    },
    act: (cubit) => cubit.loadPage(3),
    expect: () => [const MushafPageLoading(), const MushafPageLoaded(tPage3)],
    verify: (cubit) {
      expect(cubit.currentPage, 3);
      expect(cubit.getCachedPage(3), tPage3);
    },
  );

  blocTest<MushafPageCubit, MushafPageState>(
    'serves from cache directly without loading state when switching pages',
    build: () {
      when(() => mockUseCase(const GetMushafPageParams(page: 3)))
          .thenAnswer((_) async => const Right(tPage3));
      when(() => mockUseCase(const GetMushafPageParams(page: 2)))
          .thenAnswer((_) async => const Right(tPage2));
      when(() => mockUseCase(const GetMushafPageParams(page: 1)))
          .thenAnswer((_) async => const Right(tPage1));
      when(() => mockUseCase(const GetMushafPageParams(page: 4)))
          .thenAnswer((_) async => const Right(tPage4));
      return MushafPageCubit(mockUseCase);
    },
    act: (cubit) async {
      await cubit.loadPage(3);
      // Tunggu preload async selesai
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await cubit.loadPage(2);
    },
    expect: () => [
      const MushafPageLoading(),
      const MushafPageLoaded(tPage3),
      const MushafPageLoaded(tPage2),
    ],
  );

  blocTest<MushafPageCubit, MushafPageState>(
    'emits [MushafPageLoading, MushafPageError] on failure',
    build: () {
      when(() => mockUseCase(const GetMushafPageParams(page: 999))).thenAnswer(
        (_) async => const Left(
          ServerFailure(
            message: 'Nomor halaman harus antara 1 dan 604.',
            code: 'INVALID_REQUEST',
          ),
        ),
      );
      return MushafPageCubit(mockUseCase);
    },
    act: (cubit) => cubit.loadPage(999),
    expect: () => [
      const MushafPageLoading(),
      const MushafPageError(
        ServerFailure(
          message: 'Nomor halaman harus antara 1 dan 604.',
          code: 'INVALID_REQUEST',
        ),
      ),
    ],
  );
}
