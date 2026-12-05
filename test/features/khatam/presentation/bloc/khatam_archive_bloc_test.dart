import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive_pagination.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/export_khatam_archives_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_khatam_archive_share_summary_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_khatam_archive_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_khatam_archives_use_case.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_archive/khatam_archive_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_archive/khatam_archive_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_archive/khatam_archive_state.dart';

class MockGetKhatamArchivesUseCase extends Mock
    implements GetKhatamArchivesUseCase {}

class MockGetKhatamArchiveUseCase extends Mock
    implements GetKhatamArchiveUseCase {}

class MockExportKhatamArchivesUseCase extends Mock
    implements ExportKhatamArchivesUseCase {}

class MockGetKhatamArchiveShareSummaryUseCase extends Mock
    implements GetKhatamArchiveShareSummaryUseCase {}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    registerFallbackValue(const GetKhatamArchivesParams());
    l10n = await AppLocalizations.delegate.load(const Locale('id'));
  });

  late MockGetKhatamArchivesUseCase getArchives;
  late MockGetKhatamArchiveUseCase getArchive;
  late MockExportKhatamArchivesUseCase exportArchives;
  late MockGetKhatamArchiveShareSummaryUseCase getShareSummary;

  final archive = KhatamArchive(
    planId: 'plan-1',
    title: 'Khatam Ramadhan',
    startPosition: const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    startSource: 'manual',
    startDate: DateTime(2026, 9, 6),
    completedAt: DateTime.utc(2026, 10, 6),
    totalDays: 30,
    totalReading: ReadingDuration(seconds: 45000, minutes: 750, hours: 12.5),
    pagesRead: 604,
    startingSurah: const KhatamStartingSurah(number: 1, name: 'Al-Fatihah'),
    adjustmentCount: null,
  );
  final secondArchive = KhatamArchive(
    planId: 'plan-2',
    title: 'Khatam Kedua',
    startPosition: const Position(
      page: 1,
      surah: 1,
      verse: 1,
      juz: 1,
      surahNameId: 'Al-Fatihah',
      surahNameArabic: 'الفاتحة',
    ),
    startSource: 'manual',
    startDate: DateTime(2026, 8, 1),
    completedAt: DateTime.utc(2026, 8, 30),
    totalDays: 30,
    totalReading: ReadingDuration(seconds: 36000, minutes: 600, hours: 10.0),
    pagesRead: 604,
    startingSurah: const KhatamStartingSurah(number: 1, name: 'Al-Fatihah'),
    adjustmentCount: 0,
  );

  setUp(() {
    getArchives = MockGetKhatamArchivesUseCase();
    getArchive = MockGetKhatamArchiveUseCase();
    exportArchives = MockExportKhatamArchivesUseCase();
    getShareSummary = MockGetKhatamArchiveShareSummaryUseCase();
  });

  KhatamArchiveBloc buildBloc() => KhatamArchiveBloc(
    getArchives,
    getArchive,
    exportArchives,
    getShareSummary,
  );

  test('starts at initial state', () {
    expect(buildBloc().state, const KhatamArchiveInitial());
  });

  blocTest<KhatamArchiveBloc, KhatamArchiveState>(
    'loads archives and appends next page without duplicate plan IDs',
    build: () {
      when(() => getArchives(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as GetKhatamArchivesParams;
        if (params.page == 1) {
          return Right(
            KhatamArchivePagination(
              archives: [archive],
              page: 1,
              limit: 10,
              totalItems: 2,
              totalPages: 2,
              hasNextPage: true,
            ),
          );
        }
        return Right(
          KhatamArchivePagination(
            archives: [archive, secondArchive],
            page: 2,
            limit: 10,
            totalItems: 2,
            totalPages: 2,
            hasNextPage: false,
          ),
        );
      });
      return buildBloc();
    },
    act: (bloc) async {
      bloc.add(const LoadKhatamArchivesEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const LoadMoreKhatamArchivesEvent(language: 'id'));
    },
    expect: () => [
      isA<KhatamArchiveLoading>(),
      isA<KhatamArchiveLoaded>()
          .having((state) => state.archives, 'first page', [archive])
          .having((state) => state.hasNextPage, 'has next page', true),
      isA<KhatamArchiveLoaded>().having(
        (state) => state.isLoadingMore,
        'loading next page',
        true,
      ),
      isA<KhatamArchiveLoaded>()
          .having(
            (state) => state.archives.length,
            'deduplicated item count',
            2,
          )
          .having(
            (state) => state.archives.last.planId,
            'second archive',
            'plan-2',
          )
          .having((state) => state.hasNextPage, 'no more pages', false),
    ],
    verify: (_) => verify(() => getArchives(any())).called(2),
  );

  blocTest<KhatamArchiveBloc, KhatamArchiveState>(
    'retains existing archives when refreshing fails',
    build: () {
      var requestCount = 0;
      when(() => getArchives(any())).thenAnswer((invocation) async {
        requestCount++;
        final params =
            invocation.positionalArguments.single as GetKhatamArchivesParams;
        if (params.page == 1 && requestCount == 1) {
          return Right(
            KhatamArchivePagination(
              archives: [archive],
              page: 1,
              limit: 10,
              totalItems: 1,
              totalPages: 1,
              hasNextPage: false,
            ),
          );
        }
        return const Left(NetworkFailure(message: 'offline'));
      });
      return buildBloc();
    },
    act: (bloc) async {
      bloc.add(const LoadKhatamArchivesEvent(language: 'id'));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const LoadKhatamArchivesEvent(refresh: true, language: 'id'));
    },
    expect: () => [
      isA<KhatamArchiveLoading>(),
      isA<KhatamArchiveLoaded>(),
      isA<KhatamArchiveLoaded>().having(
        (state) => state.isRefreshing,
        'refreshing',
        true,
      ),
      isA<KhatamArchiveLoaded>()
          .having((state) => state.archives, 'retained archives', [archive])
          // Mapper sengaja melokalkan NETWORK_ERROR, bukan meneruskan pesan mentah.
          .having(
            (state) => state.listError,
            'refresh error',
            l10n.errorNetwork,
          ),
    ],
  );

  blocTest<KhatamArchiveBloc, KhatamArchiveState>(
    'marks share as locked on ARCHIVE_SHARE_PRO_REQUIRED',
    build: () {
      when(() => getShareSummary('plan-1')).thenAnswer(
        (_) async => const Left(
          ServerFailure(
            message: 'Pro required',
            code: 'ARCHIVE_SHARE_PRO_REQUIRED',
            statusCode: 422,
          ),
        ),
      );
      return buildBloc();
    },
    act: (bloc) =>
        bloc.add(const ShareKhatamArchiveEvent('plan-1', language: 'id')),
    expect: () => [
      isA<KhatamArchiveLoaded>().having(
        (state) => state.isSharing,
        'sharing',
        true,
      ),
      isA<KhatamArchiveLoaded>()
          .having((state) => state.isSharing, 'sharing finished', false)
          .having((state) => state.shareProRequired, 'pro locked', true)
          .having((state) => state.shareSummary, 'no summary', isNull),
    ],
  );
}
