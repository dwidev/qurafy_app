import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_bloc.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_event.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_state.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/storage_keys.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_cached_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/audio/quran_audio_cubit.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/audio/quran_audio_state.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import 'package:qurafy_app/features/quran/presentation/pages/quran_mushaf_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/test_locale_cubit.dart';

class MockQuranAudioCubit extends MockCubit<QuranAudioState>
    implements QuranAudioCubit {}

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockSavedVersesBloc extends MockBloc<SavedVersesEvent, SavedVersesState>
    implements SavedVersesBloc {}

class MockGetMushafPageUseCase extends Mock implements GetMushafPageUseCase {}

class FakeGetCachedMushafPageUseCase implements GetCachedMushafPageUseCase {
  final Map<int, MushafPage> pages = {};

  FakeGetCachedMushafPageUseCase(MushafPage page) {
    pages[page.pageNumber] = page;
  }

  @override
  MushafPage? call(int page, {int? recitationId}) => pages[page];
}

SettingsBloc _makeSettingsBloc() {
  final bloc = MockSettingsBloc();
  when(() => bloc.state).thenReturn(const SettingsInitial());
  return bloc;
}

void main() {
  final sl = GetIt.I;
  late MockGetMushafPageUseCase mockUseCase;
  late FakeGetCachedMushafPageUseCase cachedPages;

  setUpAll(() {
    // Pengguna yang sudah pernah melihat panduan gestur.
    SharedPreferences.setMockInitialValues({
      StorageKeys.mushafGestureTutorialSeen: true,
    });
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

    when(() => mockUseCase(any())).thenAnswer((inv) async {
      final params = inv.positionalArguments.first as GetMushafPageParams;
      if (params.page == 1) {
        return const Right(
          MushafPage(
            pageNumber: 1,
            totalPages: 604,
            juzNumber: 1,
            surahsOnPage: [],
            lines: [],
          ),
        );
      }
      return const Right(dummyPage);
    });

    final mockAuthBloc = MockAuthBloc();
    when(() => mockAuthBloc.state).thenReturn(const AuthInitial());
    sl.registerFactory<AuthBloc>(() => mockAuthBloc);

    final mockSavedVersesBloc = MockSavedVersesBloc();
    when(() => mockSavedVersesBloc.state)
        .thenReturn(const SavedVersesInitial());
    sl.registerFactory<SavedVersesBloc>(() => mockSavedVersesBloc);

    final mockAudioCubit = MockQuranAudioCubit();
    when(() => mockAudioCubit.state).thenReturn(const QuranAudioState());
    when(() => mockAudioCubit.stop()).thenAnswer((_) async {});
    sl.registerFactory<QuranAudioCubit>(() => mockAudioCubit);

    cachedPages = FakeGetCachedMushafPageUseCase(dummyPage);
    sl.registerFactory<MushafPageCubit>(
      () => MushafPageCubit(mockUseCase, cachedPages),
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
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: BlocProvider<LocaleCubit>.value(
            value: buildTestLocaleCubit(),
            child: BlocProvider<SettingsBloc>.value(
              value: _makeSettingsBloc(),
              child: const QuranMushafPage(initialPage: 3),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byIcon(LucideIcons.timer), findsNothing);
      expect(find.byIcon(LucideIcons.pause), findsNothing);
      expect(find.text('Perbesar Halaman Mushaf'), findsNothing);
      expect(find.byIcon(LucideIcons.target), findsNothing);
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
      cachedPages.pages[page1.pageNumber] = page1;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: BlocProvider<LocaleCubit>.value(
            value: buildTestLocaleCubit(),
            child: BlocProvider<SettingsBloc>.value(
              value: _makeSettingsBloc(),
              child: const QuranMushafPage(initialPage: 1),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('سُورَةُ الفاتحة'), findsOneWidget);
      expect(find.text('7 Ayat'), findsOneWidget);
      expect(find.text('Makkiyah'), findsOneWidget);
    },
  );
}
