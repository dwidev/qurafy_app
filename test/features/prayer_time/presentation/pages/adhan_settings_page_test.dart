import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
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

  testWidgets(
    'mode aktif menampilkan baris utama, nilai mode, dan lima waktu',
    (tester) async {
      await pumpPage(
        tester,
        stubBloc(
          const AdhanState(
            isLoading: false,
            settings: AdhanSettings(enabled: true),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Suara adzan'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(QfSectionLabel),
          matching: find.text('Suara adzan'),
        ),
        findsOneWidget,
      );
      expect(find.text('Suara waktu sholat'), findsOneWidget);
      expect(find.text('Cara berbunyi'), findsOneWidget);
      expect(find.text('Adzan'), findsOneWidget);
      expect(find.text('5 dari 5 aktif'), findsOneWidget);
      expect(find.text('Subuh'), findsOneWidget);
      expect(find.text('Isya'), findsOneWidget);
      final attributionFinder = find.text(
        'Audio adzan: Nasser al-Qatami, domain publik.',
      );
      await tester.scrollUntilVisible(attributionFinder, 250.0);
      expect(attributionFinder, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sakelar induk mati menyembunyikan baris mode dan menonaktifkan waktu',
    (tester) async {
      final bloc = stubBloc(
        const AdhanState(
          isLoading: false,
          settings: AdhanSettings(enabled: false),
        ),
      );
      await pumpPage(tester, bloc);

      expect(find.text('Cara berbunyi'), findsNothing);
      expect(find.text('0 dari 5 aktif'), findsOneWidget);
      expect(
        find.text('Nyalakan suara waktu sholat di atas untuk memilih waktu.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Subuh'));
      await tester.pump();
      verifyNever(() => bloc.add(any()));
      expect(tester.takeException(), isNull);
    },
  );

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

  testWidgets('memilih mode bunyi lewat picker mengirim AdhanSettingsChanged', (
    tester,
  ) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true, mode: PrayerSoundMode.adhan),
      ),
    );
    await pumpPage(tester, bloc);

    await tester.tap(find.text('Cara berbunyi'));
    await tester.pumpAndSettle();

    expect(find.text('Getar'), findsOneWidget);
    expect(find.text('Hening'), findsOneWidget);

    await tester.tap(find.text('Getar'));
    await tester.pumpAndSettle();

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
    'pemutaran adzan penuh, muadzin tanpa badge, exact alarm, dan uji bekerja',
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
      expect(find.text('Nasser al-Qatami'), findsOneWidget);
      expect(find.text('Pilihan lain segera hadir'), findsOneWidget);
      expect(find.byType(QfComingSoonBadge), findsNothing);

      final allowRow = find.text('Izinkan');
      await tester.scrollUntilVisible(allowRow, 250.0);
      await tester.tap(allowRow);
      await tester.pump();
      verify(
        () => bloc.add(any(that: isA<AdhanExactAlarmPermissionRequested>())),
      ).called(1);

      final testNotifRow = find.text('Uji notifikasi');
      await tester.scrollUntilVisible(testNotifRow, 250.0);
      expect(
        find.descendant(
          of: find.byType(QfSectionLabel),
          matching: find.text('Uji'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(QfSurfaceCard),
          matching: find.text('Uji'),
        ),
        findsOneWidget,
      );
      expect(find.text('Debug'), findsOneWidget);
      await tester.tap(testNotifRow);
      await tester.pump();
      verify(() => bloc.add(any(that: isA<AdhanTestScheduled>()))).called(1);

      final testPlayRow = find.text('Putar');
      await tester.scrollUntilVisible(testPlayRow, 250.0);
      await tester.tap(testPlayRow);
      await tester.pump();
      verify(() => bloc.add(any(that: isA<AdhanTestPlayRequested>())))
          .called(1);
    },
  );

  testWidgets(
    'tema gelap dan skala teks 200% tetap terbaca tanpa overflow termasuk picker',
    (tester) async {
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
      await tester.tap(find.text('Cara berbunyi'));
      await tester.pumpAndSettle();
      expect(find.text('Hening'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup').last);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Putar'), 300.0);
      expect(find.text('Putar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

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
    'batasan visual: maksimal 3 ukuran teks token, tanpa gradient, tanpa shadow baru di luar qfCardShadow',
    (tester) async {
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
        physicalSize: const Size(1170, 5000),
      );

      final pageContext = tester.element(find.byType(AdhanSettingsPage));
      final expectedCardShadow = qfCardShadow(pageContext);

      final textSizes = <double>{};
      for (final widget in tester.widgetList<Text>(find.byType(Text))) {
        final size = widget.style?.fontSize;
        if (size != null) {
          textSizes.add(size);
        }
      }

      expect(textSizes.length, lessThanOrEqualTo(3));
      expect(textSizes, everyElement(isIn(<double>[20.0, 15.0, 13.0])));

      for (final card in tester.widgetList<QfSurfaceCard>(
        find.byType(QfSurfaceCard),
      )) {
        expect(card.gradient, isNull);
        expect(card.shadow, isNull);
      }

      for (final element in find.byType(Container).evaluate()) {
        final container = element.widget as Container;
        final decoration = container.decoration;
        if (decoration is BoxDecoration) {
          expect(decoration.gradient, isNull);
          final shadows = decoration.boxShadow ?? const <BoxShadow>[];
          if (shadows.isNotEmpty) {
            final ownsCardShadow = find
                .ancestor(
                  of: find.byElementPredicate((e) => e == element),
                  matching: find.byType(QfSurfaceCard),
                )
                .evaluate()
                .isNotEmpty;
            expect(ownsCardShadow, isTrue);
            expect(shadows, equals(expectedCardShadow));
          }
        }
      }

      for (final decoratedBox in tester.widgetList<DecoratedBox>(
        find.byType(DecoratedBox),
      )) {
        final decoration = decoratedBox.decoration;
        if (decoration is BoxDecoration) {
          expect(decoration.gradient, isNull);
        }
      }

      expect(find.byType(QfComingSoonBadge), findsNothing);
    },
  );

  testWidgets(
    'struktur kartu: tiap kelompok dibungkus satu QfSurfaceCard, didahului QfSectionLabel, dan dipisah 1px edgeSoft',
    (tester) async {
      await pumpPage(
        tester,
        stubBloc(
          const AdhanState(
            isLoading: false,
            audioAvailable: true,
            needsExactAlarm: true,
            settings: AdhanSettings(enabled: true),
          ),
        ),
        physicalSize: const Size(1170, 5000),
      );

      final sectionLabels = tester
          .widgetList<QfSectionLabel>(find.byType(QfSectionLabel))
          .map((label) => label.text)
          .toList();
      expect(sectionLabels, <String>[
        'Suara adzan',
        'Waktu yang diingatkan',
        'Putar di aplikasi',
        'Uji',
      ]);

      expect(find.byType(QfSurfaceCard), findsNWidgets(4));

      QfSurfaceCard cardContaining(String text) {
        final cardFinder = find.ancestor(
          of: find.text(text),
          matching: find.byType(QfSurfaceCard),
        );
        expect(cardFinder, findsOneWidget);
        return tester.widget<QfSurfaceCard>(cardFinder);
      }

      final soundCard = cardContaining('Suara waktu sholat');
      expect(cardContaining('Cara berbunyi'), same(soundCard));

      final prayersCard = cardContaining('Subuh');
      expect(cardContaining('Dzuhur'), same(prayersCard));
      expect(cardContaining('Ashar'), same(prayersCard));
      expect(cardContaining('Maghrib'), same(prayersCard));
      expect(cardContaining('Isya'), same(prayersCard));

      final playbackCard = cardContaining('Adzan penuh saat aplikasi terbuka');
      expect(cardContaining('Pilihan muadzin'), same(playbackCard));
      expect(cardContaining('Alarm tepat waktu'), same(playbackCard));

      final testingCard = cardContaining('Uji notifikasi');
      expect(cardContaining('Putar adzan sekarang'), same(testingCard));

      expect(
        <QfSurfaceCard>{
          soundCard,
          prayersCard,
          playbackCard,
          testingCard,
        }.length,
        4,
      );

      final pageContext = tester.element(find.byType(AdhanSettingsPage));
      final edgeSoft = Theme.of(pageContext)
          .extension<QurafyColors>()!
          .edgeSoft;

      void expectInnerDividers(QfSurfaceCard card, int expectedCount) {
        final dividers = tester.widgetList<Divider>(
          find.descendant(
            of: find.byWidget(card),
            matching: find.byType(Divider),
          ),
        );
        expect(dividers.length, expectedCount);
        for (final divider in dividers) {
          expect(divider.thickness, 1.0);
          expect(divider.height, 1.0);
          expect(divider.color, edgeSoft);
        }
      }

      expectInnerDividers(soundCard, 1);
      expectInnerDividers(prayersCard, 4);
      expectInnerDividers(playbackCard, 2);
      expectInnerDividers(testingCard, 1);

      final modeRow = find
          .ancestor(
            of: find.text('Cara berbunyi'),
            matching: find.byType(InkWell),
          )
          .first;
      expect(tester.getSize(modeRow).height, 62.0);

      final subuhRow = find
          .ancestor(of: find.text('Subuh'), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(subuhRow).height, 62.0);
    },
  );

  testWidgets(
    'aksesibilitas: label pembaca layar pada switch dan target sentuh >= 48dp',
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

        final modeRow = find
            .ancestor(
              of: find.text('Cara berbunyi'),
              matching: find.byType(InkWell),
            )
            .first;
        expect(tester.getSize(modeRow).height, greaterThanOrEqualTo(48.0));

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
        final allowRow = find
            .ancestor(of: find.text('Izinkan'), matching: find.byType(InkWell))
            .first;
        expect(tester.getSize(allowRow).height, greaterThanOrEqualTo(48.0));

        await tester.scrollUntilVisible(find.text('Uji notifikasi'), 250.0);
        final testRow = find
            .ancestor(
              of: find.text('Uji notifikasi'),
              matching: find.byType(InkWell),
            )
            .first;
        expect(tester.getSize(testRow).height, greaterThanOrEqualTo(48.0));
      } finally {
        semantics.dispose();
      }
    },
  );
}
