import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_cached_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import 'package:qurafy_app/features/quran/presentation/pages/quran_mushaf_page.dart';

class MockGetMushafPageUseCase extends Mock implements GetMushafPageUseCase {}

class FakeGetCachedMushafPageUseCase implements GetCachedMushafPageUseCase {
  final MushafPage page;

  const FakeGetCachedMushafPageUseCase(this.page);

  @override
  MushafPage? call(int page, {int? recitationId}) =>
      page == this.page.pageNumber ? this.page : null;
}

void main() {
  final sl = GetIt.I;
  late MockGetMushafPageUseCase mockUseCase;

  setUpAll(() {
    registerFallbackValue(const GetMushafPageParams(page: 1));
  });

  setUp(() async {
    await sl.reset();
    mockUseCase = MockGetMushafPageUseCase();

    const dummyPage = MushafPage(
      pageNumber: 3,
      totalPages: 604,
      juzNumber: 1,
      surahsOnPage: [
        SurahOnPage(
          id: 2,
          nameSimple: 'Al-Baqarah',
          nameArabic: 'البقرة',
          nameId: 'Sapi Betina',
          startVerse: 6,
          endVerse: 16,
        ),
      ],
      lines: [
        MushafLine(
          lineNumber: 1,
          words: [
            MushafWord(
              wordId: 101,
              text: 'إِنَّ',
              verseKey: '2:10',
              surahId: 2,
              ayahNumber: 10,
              positionInLine: 1,
              charType: 'word',
              pageNumber: 3,
              lineNumber: 1,
            ),
            MushafWord(
              wordId: 102,
              text: '١٠',
              verseKey: '2:10',
              surahId: 2,
              ayahNumber: 10,
              positionInLine: 2,
              charType: 'end',
              pageNumber: 3,
              lineNumber: 1,
            ),
            MushafWord(
              wordId: 103,
              text: 'وَإِذَا',
              verseKey: '2:11',
              surahId: 2,
              ayahNumber: 11,
              positionInLine: 3,
              charType: 'word',
              pageNumber: 3,
              lineNumber: 1,
            ),
          ],
        ),
      ],
    );

    when(() => mockUseCase(any()))
        .thenAnswer((_) async => const Right(dummyPage));

    sl.registerFactory<MushafPageCubit>(
      () => MushafPageCubit(
        mockUseCase,
        FakeGetCachedMushafPageUseCase(dummyPage),
      ),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets(
    'mode global reader: tidak ada timer dan tidak ada overlay informasi zoom',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: const QuranMushafPage(initialPage: 3),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(LucideIcons.timer), findsNothing);
      expect(find.byIcon(LucideIcons.pause), findsNothing);
      expect(find.text('Perbesar Halaman Mushaf'), findsNothing);
      expect(find.text('TARGET JADWAL'), findsNothing);
    },
  );

  testWidgets(
    'halaman 1 (Al-Fatihah) memakai custom opening view dan hanya menampilkan tepat satu header surah',
    (tester) async {
      const page1 = MushafPage(
        pageNumber: 1,
        totalPages: 604,
        juzNumber: 1,
        surahsOnPage: [
          SurahOnPage(
            id: 1,
            nameSimple: 'Al-Fatihah',
            nameArabic: 'الفاتحة',
            nameId: 'Pembukaan',
            startVerse: 1,
            endVerse: 7,
          ),
        ],
        lines: [
          MushafLine(
            lineNumber: 9,
            words: [
              MushafWord(
                wordId: 1,
                text: 'بِسْمِ ٱللَّهِ',
                verseKey: '1:1',
                surahId: 1,
                ayahNumber: 1,
                positionInLine: 1,
                charType: 'word',
                pageNumber: 1,
                lineNumber: 9,
              ),
            ],
          ),
        ],
      );

      reset(mockUseCase);
      when(() => mockUseCase(any()))
          .thenAnswer((_) async => const Right(page1));

      await tester.pumpWidget(
        MaterialApp(
          theme: QurafyTheme.light,
          home: const QuranMushafPage(initialPage: 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('سُورَةُ الفاتحة'), findsOneWidget);
      expect(find.text('7 Ayat'), findsOneWidget);
      expect(find.text('Makkiyah'), findsOneWidget);
    },
  );
}
