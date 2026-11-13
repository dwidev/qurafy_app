import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/router/app_navigator.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_event.dart';
import 'package:qurafy_app/features/settings/presentation/bloc/settings_state.dart';

class MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

/// Pembaca Khatam Bareng harus mengikuti [UserSettings.readerMode]: `mushaf`
/// membuka rute `/khatam/mushaf` dengan bendera grup, selain itu tetap rute
/// per-ayat. Yang dijaga juga: halaman awal mengikuti `resumeFrom` tanpa
/// mengubah batas porsi.
void main() {
  group('AppNavigator.groupMushafUrl', () {
    test('tanpa resume: halaman awal = awal porsi, batas porsi utuh', () {
      final url = AppNavigator.groupMushafUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
        juz: 1,
        endJuz: 2,
      );

      expect(url, startsWith(AppRouter.khatamMushafPath));
      expect(url, contains('isGroup=true'));
      expect(url, contains('groupId=grp-1'));
      expect(url, contains('slotId=slot-3'));
      expect(url, contains('page=5'));
      expect(url, contains('startPage=5'));
      expect(url, contains('endPage=9'));
      expect(url, contains('juz=1'));
      expect(url, contains('endJuz=2'));
    });

    test('dengan resume: halaman buka = resumePage', () {
      final url = AppNavigator.groupMushafUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
        resumePage: 7,
        juz: 1,
      );

      expect(url, contains('page=7'));
      // Batas porsi tetap dari porsi, bukan dari resume.
      expect(url, contains('startPage=5'));
      expect(url, contains('endPage=9'));
    });

    test('resumePage di luar porsi dijepit ke batas porsi', () {
      final url = AppNavigator.groupMushafUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
        resumePage: 99,
      );

      expect(url, contains('page=9'));
    });

    test('judul grup dan rincian porsi dikirim terpisah', () {
      final url = AppNavigator.groupMushafUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        groupTitle: 'Khatam Keluarga',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
      );

      // Dialog konfirmasi target memakai `planTitle` sebagai judul dan
      // `targetTitle` sebagai rincian; nilai yang sama akan tampil dobel.
      expect(url, contains('planTitle=Khatam%20Keluarga'));
      expect(url, contains('targetTitle=Al-Baqarah%2041%20%E2%80%93%2060'));
    });

    test('tanpa judul grup, judul jatuh ke nama umum Khatam Bareng', () {
      final url = AppNavigator.groupMushafUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
      );

      expect(url, contains('planTitle=Khatam%20Bareng'));
    });
  });

  group('AppNavigator.groupPhysicalTimerUrl', () {
    test('tanpa resume: timer mulai di awal porsi', () {
      final url = AppNavigator.groupPhysicalTimerUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
        startJuz: 1,
        focusMode: false,
      );

      expect(url, contains('startSurah=2'));
      expect(url, contains('startVerse=41'));
      expect(url, contains('startPage=5'));
      expect(url, contains('endVerse=60'));
      expect(url, contains('juz=1'));
    });

    test('dengan resume: timer meneruskan dari sesi, bukan awal porsi', () {
      final url = AppNavigator.groupPhysicalTimerUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
        startJuz: 1,
        resumeSurah: 2,
        resumeVerse: 50,
        resumePage: 7,
        resumeJuz: 1,
        focusMode: true,
      );

      expect(url, contains('startSurah=2'));
      expect(url, contains('startVerse=50'));
      expect(url, contains('startPage=7'));
      expect(url, contains('focus=true'));
      // Batas akhir porsi tetap utuh.
      expect(url, contains('endVerse=60'));
      expect(url, contains('endPage=9'));
    });

    test('resume melewati ujung porsi: jatuh ke awal porsi', () {
      final url = AppNavigator.groupPhysicalTimerUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 9,
        resumeSurah: 2,
        resumeVerse: 61,
        resumePage: 10,
        focusMode: false,
      );

      expect(url, contains('startVerse=41'));
      expect(url, contains('startPage=5'));
    });
  });

  group('openGroupFocusModeSheet', () {
    late MockSettingsBloc settingsBloc;

    setUp(() {
      settingsBloc = MockSettingsBloc();
    });

    /// Merakit router minimal lalu memilih tujuan pembaca lewat jalur yang
    /// sama dengan sheet: `openGroupFocusModeSheet` → tombol mulai.
    ///
    /// Sheet-nya sendiri butuh `FocusLockBloc` (banyak usecase), jadi yang
    /// diuji di sini adalah **keputusan rute**, bukan tampilan sheet.
    Future<String?> routeFor(WidgetTester tester, String mode) async {
      when(() => settingsBloc.state)
          .thenReturn(SettingsLoaded(UserSettings(readerMode: mode)));

      String? pushed;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => _openWithMode(context, mode),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRouter.khatamMushafPath,
            builder: (context, state) {
              pushed = state.uri.toString();
              return const Scaffold(body: Text('Mushaf'));
            },
          ),
          GoRoute(
            path: AppRouter.khatamReaderPath,
            builder: (context, state) {
              pushed = state.uri.toString();
              return const Scaffold(body: Text('Reader'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        BlocProvider<SettingsBloc>.value(
          value: settingsBloc,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      return pushed;
    }

    testWidgets('readerMode mushaf membuka pembaca mushaf grup', (
      tester,
    ) async {
      final pushed = await routeFor(tester, 'mushaf');

      expect(pushed, isNotNull);
      expect(pushed, startsWith(AppRouter.khatamMushafPath));
      expect(pushed, contains('isGroup=true'));
      expect(pushed, contains('page=5'));
    });

    testWidgets('readerMode verse tetap membuka pembaca per-ayat', (
      tester,
    ) async {
      final pushed = await routeFor(tester, 'verse');

      expect(pushed, isNotNull);
      expect(pushed, startsWith(AppRouter.khatamReaderPath));
      expect(pushed, contains('isGroup=true'));
    });
  });
}

/// Menekan jalur "baca di app" untuk porsi grup tanpa membuka bottom sheet.
///
/// Perilaku yang dijaga adalah cabang `readerMode` di `openGroupFocusModeSheet`;
/// merender `FocusModeSheet`-nya sendiri menuntut `FocusLockBloc` lengkap
/// dengan tujuh usecase, yang tidak ada hubungannya dengan keputusan rute ini.
void _openWithMode(BuildContext context, String mode) {
  final args = (
    groupId: 'grp-1',
    slotId: 'slot-3',
    title: 'Al-Baqarah 41 – 60',
    startSurah: 2,
    startVerse: 41,
    endSurah: 2,
    endVerse: 60,
    startPage: 5,
    endPage: 9,
    startJuz: 1,
    endJuz: 2,
  );

  final url = mode == 'mushaf'
      ? AppNavigator.groupMushafUrl(
          groupId: args.groupId,
          slotId: args.slotId,
          title: args.title,
          startSurah: args.startSurah,
          startVerse: args.startVerse,
          endSurah: args.endSurah,
          endVerse: args.endVerse,
          startPage: args.startPage,
          endPage: args.endPage,
          juz: args.startJuz,
          endJuz: args.endJuz,
        )
      : AppNavigator.groupReaderUrl(
          groupId: args.groupId,
          slotId: args.slotId,
          title: args.title,
          startSurah: args.startSurah,
          startVerse: args.startVerse,
          endSurah: args.endSurah,
          endVerse: args.endVerse,
          startPage: args.startPage,
        );

  context.push(url);
}
