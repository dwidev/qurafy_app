import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/audio/quran_audio_cubit.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/audio/quran_audio_state.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_bloc.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_event.dart';
import 'package:qurafy_app/features/saved_verses/presentation/bloc/saved_verses_state.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/today_schedule/today_schedule_state.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/khatam_mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/entities/mushaf_page.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_cached_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/domain/usecases/get_mushaf_page_use_case.dart';
import 'package:qurafy_app/features/quran/presentation/bloc/mushaf/mushaf_page_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/test_locale_cubit.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockSavedVersesBloc extends MockBloc<SavedVersesEvent, SavedVersesState>
    implements SavedVersesBloc {}

class MockQuranAudioCubit extends MockCubit<QuranAudioState>
    implements QuranAudioCubit {}

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class MockTodayScheduleBloc
    extends MockBloc<TodayScheduleEvent, TodayScheduleState>
    implements TodayScheduleBloc {}

class MockGetMushafPageUseCase extends Mock implements GetMushafPageUseCase {}

class FakeGetCachedMushafPageUseCase implements GetCachedMushafPageUseCase {
  final MushafPage page;

  const FakeGetCachedMushafPageUseCase(this.page);

  @override
  MushafPage? call(int page, {int? recitationId}) =>
      page == this.page.pageNumber ? this.page : null;
}

SettingsBloc _makeSettingsBloc() {
  final bloc = MockSettingsBloc();
  when(() => bloc.state).thenReturn(const SettingsInitial());
  return bloc;
}

void main() {
  final sl = GetIt.I;
  late MockGetMushafPageUseCase mockUseCase;

  setUpAll(() {
    registerFallbackValue(const GetMushafPageParams(page: 1));
  });

  setUp(() async {
    // Panduan gestur hanya tampil bila preferensi perangkat belum ditandai.
    SharedPreferences.setMockInitialValues({});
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

    final mockTodayScheduleBloc = MockTodayScheduleBloc();
    when(() => mockTodayScheduleBloc.state)
        .thenReturn(const TodayScheduleInitial());
    sl.registerFactory<TodayScheduleBloc>(() => mockTodayScheduleBloc);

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
    'mode personal plan schedule: muncul overlay zoom, lalu konfirmasi bacaan, baru timer jalan',
    (tester) async {
      await tester.pumpWidget(
        BlocProvider<LocaleCubit>.value(
          value: buildTestLocaleCubit(),
          child: MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,

            theme: QurafyTheme.light,
            home: BlocProvider<SettingsBloc>.value(
              value: _makeSettingsBloc(),
              child: const KhatamMushafPage(
                initialPage: 3,
                planTitle: 'Target Khatam 30 Hari',
                targetTitle: 'Al-Baqarah 6 → 16',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2500));

      // Panduan gestur bergilir; fase cubit (zoom) tampil di tengah putaran.
      expect(find.text('Perbesar Halaman'), findsOneWidget);
      expect(find.text('Konfirmasi target bacaan'), findsNothing);
      // Tombol "Mulai Membaca" baru aktif setelah satu putaran panduan selesai.
      await tester.pump(const Duration(milliseconds: 4200));
      await tester.tap(find.text('Mulai Membaca'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Konfirmasi target bacaan'), findsOneWidget);
      expect(find.text('Al-Baqarah 6 → 16'), findsWidgets);
      expect(find.text('Target Khatam 30 Hari'), findsWidgets);

      final confirmBtn = find.widgetWithText(QfButton, 'Mulai Membaca');
      expect(confirmBtn, findsOneWidget);

      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Konfirmasi target bacaan'), findsNothing);
      // Pita target sesi tampil di header (ikon target + judul target).
      expect(find.byIcon(LucideIcons.target), findsOneWidget);
      expect(find.byIcon(LucideIcons.timer), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text('00:02'), findsOneWidget);
    },
  );

  testWidgets(
    'mode plan: ayat setelah target di-blur dan muncul banner Target Besok, serta dibatasi pada halaman target',
    (tester) async {
      await tester.pumpWidget(
        BlocProvider<LocaleCubit>.value(
          value: buildTestLocaleCubit(),
          child: MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,

            theme: QurafyTheme.light,
            home: BlocProvider<SettingsBloc>.value(
              value: _makeSettingsBloc(),
              child: const KhatamMushafPage(
                initialPage: 3,
                planTitle: 'Target Khatam 30 Hari',
                targetTitle: 'Al-Baqarah 10',
                endPosition: Position(
                  page: 3,
                  surah: 2,
                  verse: 10,
                  juz: 1,
                  surahNameId: 'Al-Baqarah',
                  surahNameArabic: 'البقرة',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 6800));

      // Dismiss overlay & dialog
      await tester.tap(find.text('Mulai Membaca'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final confirmBtn = find.widgetWithText(QfButton, 'Mulai Membaca');
      await tester.tap(confirmBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Info Bagian Besok dengan ikon gembok muncul karena ada ayat 11 pada halaman 3
      expect(find.text('Bagian Besok'), findsOneWidget);
      expect(find.byIcon(LucideIcons.lock), findsOneWidget);

      // Verifikasi ada widget ImageFiltered untuk ayat yang diblur
      expect(find.byType(ImageFiltered), findsWidgets);

      // Verifikasi pembatasan halaman target: hanya halaman 3 yang tersedia,
      // jadi pembaca tidak bisa menggeser ke halaman 4.
      final pageViewFinder = find.byType(PageView);
      expect(pageViewFinder, findsOneWidget);
      final pageView = tester.widget<PageView>(pageViewFinder);
      expect(
        (pageView.childrenDelegate as SliverChildBuilderDelegate)
            .estimatedChildCount,
        1,
      );
    },
  );

  testWidgets('back saat sesi berjalan memunculkan dialog konfirmasi keluar', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: buildTestLocaleCubit(),
        child: MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,

          theme: QurafyTheme.light,
          home: BlocProvider<SettingsBloc>.value(
            value: _makeSettingsBloc(),
            child: const KhatamMushafPage(
              initialPage: 3,
              planTitle: 'Target Khatam 30 Hari',
              targetTitle: 'Al-Baqarah 6 -> 16',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 6800));
    await tester.tap(find.text('Mulai Membaca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.widgetWithText(QfButton, 'Mulai Membaca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byIcon(LucideIcons.chevronLeft));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Keluar dari sesi?'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Keluar dari sesi?'), findsNothing);
  });
}
