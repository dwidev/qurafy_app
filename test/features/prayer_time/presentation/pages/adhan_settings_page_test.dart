import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/chips/qf_coming_soon_badge.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/adhan_settings.dart';
import 'package:qurafy_app/features/prayer_time/domain/entities/prayer_schedule.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/adhan_state.dart';
import 'package:qurafy_app/features/prayer_time/presentation/pages/adhan_settings_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../helpers/test_locale_cubit.dart';

class MockAdhanBloc extends Mock implements AdhanBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(const AdhanNoticeDismissed());
  });

  Widget wrap(AdhanBloc bloc, {bool dark = false, double textScale = 1.0}) {
    return MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: dark ? QurafyTheme.dark : QurafyTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: BlocProvider<LocaleCubit>.value(
        value: buildTestLocaleCubit(),
        child: BlocProvider<AdhanBloc>.value(
          value: bloc,
          child: const AdhanSettingsPage(),
        ),
      ),
    );
  }

  AdhanBloc stubBloc(AdhanState state) {
    final bloc = MockAdhanBloc();
    when(() => bloc.state).thenReturn(state);
    when(() => bloc.stream).thenAnswer((_) => const Stream.empty());
    return bloc;
  }

  Future<void> pumpPage(
    WidgetTester tester,
    AdhanBloc bloc, {
    bool dark = false,
    Size physicalSize = const Size(1170, 2532),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(bloc, dark: dark, textScale: textScale));
    await tester.pump();
  }

  testWidgets('mode aktif menampilkan status, tab mode, dan lima waktu', (
    tester,
  ) async {
    await pumpPage(
      tester,
      stubBloc(
        const AdhanState(
          isLoading: false,
          settings: AdhanSettings(enabled: true),
        ),
      ),
    );

    expect(find.text('Suara waktu sholat'), findsOneWidget);
    expect(find.text('Adzan · 5 waktu'), findsOneWidget);
    expect(find.text('Cara berbunyi'), findsOneWidget);
    expect(find.text('Hening'), findsOneWidget);
    expect(find.text('5 dari 5 aktif'), findsOneWidget);
    expect(find.text('Subuh'), findsOneWidget);
    expect(find.text('Isya'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sakelar induk mati menyembunyikan pilihan mode', (tester) async {
    await pumpPage(
      tester,
      stubBloc(
        const AdhanState(
          isLoading: false,
          settings: AdhanSettings(enabled: false),
        ),
      ),
    );

    expect(find.text('Mati'), findsAtLeastNWidgets(1));
    expect(find.text('Cara berbunyi'), findsNothing);
    expect(
      find.text('Nyalakan suara waktu sholat di atas untuk memilih waktu.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('mengubah sakelar induk mengirim AdhanSettingsChanged', (
    tester,
  ) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true),
      ),
    );
    await pumpPage(tester, bloc);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    final event =
        verify(() => bloc.add(captureAny(that: isA<AdhanSettingsChanged>())))
                .captured
                .single
            as AdhanSettingsChanged;
    expect(event.language, 'id');
    expect(event.settings.enabled, isFalse);
  });

  testWidgets('memilih mode bunyi mengirim AdhanSettingsChanged', (
    tester,
  ) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true, mode: PrayerSoundMode.adhan),
      ),
    );
    await pumpPage(tester, bloc);

    await tester.tap(find.text('Getar'));
    await tester.pump();

    final event =
        verify(() => bloc.add(captureAny(that: isA<AdhanSettingsChanged>())))
                .captured
                .single
            as AdhanSettingsChanged;
    expect(event.settings.mode, PrayerSoundMode.vibrateOnly);
    expect(event.language, 'id');
  });

  testWidgets('mengubah sakelar waktu sholat mengirim AdhanSettingsChanged', (
    tester,
  ) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true),
      ),
    );
    await pumpPage(tester, bloc);

    final subuhFinder = find.text('Subuh');
    await tester.scrollUntilVisible(subuhFinder, 200.0);
    await tester.tap(subuhFinder);
    await tester.pump();

    final event =
        verify(() => bloc.add(captureAny(that: isA<AdhanSettingsChanged>())))
                .captured
                .single
            as AdhanSettingsChanged;
    expect(event.settings.activePrayers.contains(PrayerType.subuh), isFalse);
  });

  testWidgets(
    'pemutaran adzan penuh, muadzin segera hadir, exact alarm, dan uji bekerja',
    (tester) async {
      final bloc = stubBloc(
        const AdhanState(
          isLoading: false,
          audioAvailable: true,
          needsExactAlarm: true,
          settings: AdhanSettings(enabled: true, playFullAdhanInApp: true),
        ),
      );
      await pumpPage(tester, bloc);

      final fullAdhanTitle = find.text('Adzan penuh saat aplikasi terbuka');
      await tester.scrollUntilVisible(fullAdhanTitle, 250.0);
      await tester.tap(fullAdhanTitle);
      await tester.pump();

      final fullAdhanEvent =
          verify(() => bloc.add(captureAny(that: isA<AdhanSettingsChanged>())))
                  .captured
                  .single
              as AdhanSettingsChanged;
      expect(fullAdhanEvent.settings.playFullAdhanInApp, isFalse);

      await tester.scrollUntilVisible(find.text('Pilihan muadzin'), 250.0);
      expect(find.byType(QfComingSoonBadge), findsOneWidget);

      final allowButton = find.text('Izinkan');
      await tester.scrollUntilVisible(allowButton, 250.0);
      await tester.tap(allowButton);
      await tester.pump();
      verify(
        () => bloc.add(any(that: isA<AdhanExactAlarmPermissionRequested>())),
      ).called(1);

      final testNotifButton = find.text('Uji');
      await tester.scrollUntilVisible(testNotifButton, 250.0);
      expect(find.text('Debug'), findsOneWidget);
      await tester.tap(testNotifButton);
      await tester.pump();
      verify(() => bloc.add(any(that: isA<AdhanTestScheduled>()))).called(1);

      final testPlayButton = find.text('Putar');
      await tester.scrollUntilVisible(testPlayButton, 250.0);
      await tester.tap(testPlayButton);
      await tester.pump();
      verify(() => bloc.add(any(that: isA<AdhanTestPlayRequested>())))
          .called(1);
    },
  );

  testWidgets('tema gelap dan skala teks 200% tetap terbaca tanpa overflow', (
    tester,
  ) async {
    await pumpPage(
      tester,
      stubBloc(
        const AdhanState(
          isLoading: false,
          audioAvailable: true,
          needsExactAlarm: true,
          settings: AdhanSettings(enabled: true),
          notice: 'Berkas suara adzan belum tersedia.',
        ),
      ),
      dark: true,
      physicalSize: const Size(1080, 2340),
      textScale: 2.0,
    );

    expect(find.text('Suara waktu sholat'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Putar'), 300.0);
    expect(find.text('Putar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catatan tampil dan bisa ditutup', (tester) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true),
        notice: 'Berkas suara adzan belum tersedia.',
      ),
    );
    await pumpPage(tester, bloc);

    expect(find.text('Berkas suara adzan belum tersedia.'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pump();

    verify(() => bloc.add(any(that: isA<AdhanNoticeDismissed>()))).called(1);
  });

  testWidgets('keadaan memuat menampilkan label status', (tester) async {
    await pumpPage(tester, stubBloc(const AdhanState(isLoading: true)));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Memuat pengaturan adzan...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'aksesibilitas: label pembaca layar pada switch dan target >= 48dp',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpPage(
          tester,
          stubBloc(
            const AdhanState(
              isLoading: false,
              audioAvailable: true,
              needsExactAlarm: true,
              settings: AdhanSettings(enabled: true),
              notice: 'Catatan uji.',
            ),
          ),
        );

        expect(
          find.bySemanticsLabel('Aktifkan suara waktu sholat'),
          findsOneWidget,
        );

        final closeSize = tester.getSize(find.byTooltip('Tutup'));
        expect(closeSize.width, greaterThanOrEqualTo(48.0));
        expect(closeSize.height, greaterThanOrEqualTo(48.0));

        final backSize = tester.getSize(find.byTooltip('Kembali'));
        expect(backSize.width, greaterThanOrEqualTo(48.0));
        expect(backSize.height, greaterThanOrEqualTo(48.0));

        await tester.scrollUntilVisible(find.text('Subuh'), 200.0);
        expect(find.bySemanticsLabel('Pengingat waktu Subuh'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Adzan penuh saat aplikasi terbuka'),
          250.0,
        );
        expect(
          find.bySemanticsLabel('Putar adzan penuh saat aplikasi terbuka'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(find.text('Izinkan'), 250.0);
        final allowBtn = find.ancestor(
          of: find.text('Izinkan'),
          matching: find.byType(ElevatedButton),
        );
        expect(tester.getSize(allowBtn).height, greaterThanOrEqualTo(48.0));

        await tester.scrollUntilVisible(find.text('Uji'), 250.0);
        final testBtn = find.ancestor(
          of: find.text('Uji'),
          matching: find.byType(ElevatedButton),
        );
        expect(tester.getSize(testBtn).height, greaterThanOrEqualTo(48.0));
      } finally {
        semantics.dispose();
      }
    },
  );
}
