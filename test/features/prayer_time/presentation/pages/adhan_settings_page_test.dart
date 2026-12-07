import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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

/// Memuat font sans-serif proporsional dari SDK Flutter agar pengukuran
/// overflow teks di uji widget mencerminkan lebar huruf nyata, bukan kotak Ahem.
Future<bool> _loadProportionalTestFont() async {
  Directory current = File(Platform.resolvedExecutable).parent;
  Directory? fontsDir;
  for (var depth = 0; depth < 8; depth++) {
    final direct = Directory('${current.path}/material_fonts');
    if (direct.existsSync()) {
      fontsDir = direct;
      break;
    }
    final nested = Directory(
      '${current.path}/bin/cache/artifacts/material_fonts',
    );
    if (nested.existsSync()) {
      fontsDir = nested;
      break;
    }
    final parent = current.parent;
    if (parent.path == current.path) break;
    current = parent;
  }
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (fontsDir == null && flutterRoot != null && flutterRoot.isNotEmpty) {
    final envDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
    if (envDir.existsSync()) {
      fontsDir = envDir;
    }
  }
  if (fontsDir == null) return false;

  final regular = File('${fontsDir.path}/Roboto-Regular.ttf');
  final medium = File('${fontsDir.path}/Roboto-Medium.ttf');
  if (!regular.existsSync() || !medium.existsSync()) return false;

  final loader = FontLoader('Inter')
    ..addFont(
      Future.value(
        ByteData.sublistView(Uint8List.fromList(regular.readAsBytesSync())),
      ),
    )
    ..addFont(
      Future.value(
        ByteData.sublistView(Uint8List.fromList(medium.readAsBytesSync())),
      ),
    );
  await loader.load();
  return true;
}

void main() {
  setUpAll(() {
    registerFallbackValue(const AdhanNoticeDismissed());
  });

  Widget wrap(
    AdhanBloc bloc, {
    bool dark = false,
    double textScale = 1.0,
    Locale locale = const Locale('id'),
  }) {
    return MaterialApp(
      locale: locale,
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
    Locale locale = const Locale('id'),
  }) async {
    tester.view.physicalSize = physicalSize;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrap(bloc, dark: dark, textScale: textScale, locale: locale),
    );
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
          matching: find.text('Umum'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(QfSurfaceCard),
          matching: find.text('Suara adzan'),
        ),
        findsOneWidget,
      );
      expect(find.text('Suara'), findsOneWidget);
      expect(find.text('Adzan'), findsOneWidget);
      expect(find.text('5/5 aktif'), findsOneWidget);
      expect(find.text('Subuh'), findsOneWidget);
      expect(find.text('Isya'), findsOneWidget);
      final attributionFinder = find.text(
        'Suara adzan: Nasser al-Qatami, domain publik.',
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

      expect(find.text('Suara'), findsNothing);
      expect(find.text('0/5 aktif'), findsOneWidget);
      expect(
        find.text('Aktifkan suara adzan untuk memilih waktu.'),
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

  testWidgets('memilih mode suara lewat picker mengirim AdhanSettingsChanged', (
    tester,
  ) async {
    final bloc = stubBloc(
      const AdhanState(
        isLoading: false,
        settings: AdhanSettings(enabled: true, mode: PrayerSoundMode.adhan),
      ),
    );
    await pumpPage(tester, bloc);

    await tester.tap(find.text('Suara'));
    await tester.pumpAndSettle();

    expect(find.text('Getar'), findsOneWidget);
    expect(find.text('Senyap'), findsOneWidget);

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

      final fullAdhanTitle = find.text('Adzan penuh');
      await tester.scrollUntilVisible(fullAdhanTitle, 250.0);
      expect(find.text('Saat aplikasi terbuka'), findsOneWidget);
      await tester.tap(fullAdhanTitle);
      await tester.pump();

      final fullAdhanEvent =
          verify(() => bloc.add(captureAny(that: isA<AdhanSettingsChanged>())))
                  .captured
                  .single
              as AdhanSettingsChanged;
      expect(fullAdhanEvent.settings.playFullAdhanInApp, isFalse);

      await tester.scrollUntilVisible(find.text('Muadzin'), 250.0);
      expect(find.text('Nasser al-Qatami'), findsOneWidget);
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

      final testPlayRow = find.text('Uji suara');
      await tester.scrollUntilVisible(testPlayRow, 250.0);
      expect(find.text('Putar'), findsOneWidget);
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

      expect(
        find.descendant(
          of: find.byType(QfSurfaceCard),
          matching: find.text('Suara adzan'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Suara'));
      await tester.pumpAndSettle();
      expect(find.text('Senyap'), findsOneWidget);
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
        'Umum',
        'Waktu adzan',
        'Pemutaran',
        'Uji',
      ]);

      expect(find.byType(QfSurfaceCard), findsNWidgets(4));

      QfSurfaceCard cardContaining(String text) {
        final cardFinder = find.ancestor(
          of: find.descendant(
            of: find.byType(QfSurfaceCard),
            matching: find.text(text),
          ),
          matching: find.byType(QfSurfaceCard),
        );
        expect(cardFinder, findsOneWidget);
        return tester.widget<QfSurfaceCard>(cardFinder);
      }

      final soundCard = cardContaining('Suara adzan');
      expect(cardContaining('Suara'), same(soundCard));

      final prayersCard = cardContaining('Subuh');
      expect(cardContaining('Dzuhur'), same(prayersCard));
      expect(cardContaining('Ashar'), same(prayersCard));
      expect(cardContaining('Maghrib'), same(prayersCard));
      expect(cardContaining('Isya'), same(prayersCard));

      final playbackCard = cardContaining('Adzan penuh');
      expect(cardContaining('Muadzin'), same(playbackCard));
      expect(cardContaining('Alarm tepat'), same(playbackCard));

      final testingCard = cardContaining('Uji notifikasi');
      expect(cardContaining('Uji suara'), same(testingCard));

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
          .ancestor(of: find.text('Suara'), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(modeRow).height, 62.0);

      final subuhRow = find
          .ancestor(of: find.text('Subuh'), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(subuhRow).height, 62.0);

      final testSoundRow = find
          .ancestor(of: find.text('Uji suara'), matching: find.byType(InkWell))
          .first;
      expect(tester.getSize(testSoundRow).height, 62.0);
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

        expect(find.bySemanticsLabel('Aktifkan suara adzan'), findsOneWidget);

        final closeSize = tester.getSize(find.byTooltip('Tutup'));
        expect(closeSize.width, greaterThanOrEqualTo(48.0));
        expect(closeSize.height, greaterThanOrEqualTo(48.0));

        final backSize = tester.getSize(find.byTooltip('Kembali'));
        expect(backSize.width, greaterThanOrEqualTo(48.0));
        expect(backSize.height, greaterThanOrEqualTo(48.0));

        final modeRow = find
            .ancestor(of: find.text('Suara'), matching: find.byType(InkWell))
            .first;
        expect(tester.getSize(modeRow).height, greaterThanOrEqualTo(48.0));

        await tester.scrollUntilVisible(find.text('Subuh'), 200.0);
        expect(find.bySemanticsLabel('Pengingat waktu Subuh'), findsOneWidget);

        await tester.scrollUntilVisible(find.text('Adzan penuh'), 250.0);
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

  testWidgets(
    'semua label seksi dan baris muat satu baris tanpa elipsis atau overflow di lebar 320dp dengan textScaler 1.3',
    (tester) async {
      final hasRealFont = await _loadProportionalTestFont();
      expect(
        hasRealFont,
        isTrue,
        reason: 'font proporsional dari SDK Flutter harus tersedia',
      );

      void expectSingleLine(
        Finder finder,
        String name, {
        bool forbidEllipsis = true,
      }) {
        expect(finder, findsOneWidget, reason: '$name harus tampil');
        if (forbidEllipsis) {
          final text = tester.widget<Text>(finder);
          expect(
            text.overflow,
            isNot(TextOverflow.ellipsis),
            reason: '$name tidak boleh mengandalkan elipsis',
          );
        }
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        );
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: '$name tidak boleh terpotong di 320dp 1.3x',
        );
        final singleLine = TextPainter(
          text: paragraph.text,
          textDirection: paragraph.textDirection,
          textScaler: paragraph.textScaler,
        )..layout();
        final bounded = TextPainter(
          text: paragraph.text,
          textDirection: paragraph.textDirection,
          textScaler: paragraph.textScaler,
        )..layout(maxWidth: paragraph.constraints.maxWidth);
        expect(
          bounded.computeLineMetrics().length,
          1,
          reason: '$name tidak boleh membungkus dua baris',
        );
        expect(
          paragraph.size.height,
          lessThanOrEqualTo(singleLine.height + 0.5),
          reason: 'tinggi render $name melebihi satu baris',
        );
      }

      void expectSectionSingleLine(String label, String localeCode) {
        expect(
          label.trim().split(RegExp(r'\s+')).length,
          lessThanOrEqualTo(2),
          reason: 'seksi "$label" ($localeCode) maksimal dua kata',
        );
        final sectionFinder = find.descendant(
          of: find.byType(QfSectionLabel),
          matching: find.text(label),
        );
        expectSingleLine(sectionFinder, 'Seksi "$label" ($localeCode)');
      }

      final cases = <(Locale, Map<String, List<String>>)>[
        (
          const Locale('id'),
          <String, List<String>>{
            'appBar': <String>['Suara adzan'],
            'sections': <String>['Umum', 'Waktu adzan', 'Pemutaran', 'Uji'],
            'sectionTrailings': <String>['5/5 aktif', 'Debug'],
            'rows': <String>[
              'Suara adzan',
              'Suara',
              'Subuh',
              'Dzuhur',
              'Ashar',
              'Maghrib',
              'Isya',
              'Adzan penuh',
              'Muadzin',
              'Alarm tepat',
              'Uji notifikasi',
              'Uji suara',
            ],
            'subtitles': <String>[
              'Saat aplikasi terbuka',
              'Agar tidak terlambat',
              '1 menit lagi',
            ],
            'unavailableSubtitle': <String>['Suara belum tersedia'],
            'pickerTrigger': <String>['Suara'],
            'pickerLabels': <String>['Suara', 'Adzan', 'Getar', 'Senyap'],
            'pickerDescriptions': <String>[
              'Suara adzan dan getar',
              'Getar tanpa suara',
              'Notifikasi tanpa suara dan getar',
            ],
            'values': <String>[
              'Adzan',
              'Nasser al-Qatami',
              'Izinkan',
              'Uji',
              'Putar',
            ],
            'closeTooltip': <String>['Tutup'],
          },
        ),
        (
          const Locale('en'),
          <String, List<String>>{
            'appBar': <String>['Adhan sound'],
            'sections': <String>['General', 'Adhan times', 'Playback', 'Test'],
            'sectionTrailings': <String>['5/5 active', 'Debug'],
            'rows': <String>[
              'Adhan sound',
              'Sound',
              'Fajr',
              'Dhuhr',
              'Asr',
              'Maghrib',
              'Isha',
              'Full adhan',
              'Muezzin',
              'Exact alarm',
              'Test notification',
              'Test sound',
            ],
            'subtitles': <String>[
              'While app is open',
              'For on-time alerts',
              'In 1 minute',
            ],
            'unavailableSubtitle': <String>['Sound unavailable'],
            'pickerTrigger': <String>['Sound'],
            'pickerLabels': <String>['Sound', 'Adhan', 'Vibrate', 'Silent'],
            'pickerDescriptions': <String>[
              'Adhan sound and vibration',
              'Vibrate without sound',
              'No sound or vibration',
            ],
            'values': <String>[
              'Adhan',
              'Nasser al-Qatami',
              'Allow',
              'Test',
              'Play',
            ],
            'closeTooltip': <String>['Close'],
          },
        ),
      ];

      for (final (locale, labels) in cases) {
        final code = locale.languageCode;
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
          physicalSize: const Size(960, 4800),
          textScale: 1.3,
          locale: locale,
        );

        expect(tester.takeException(), isNull);

        expectSingleLine(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(labels['appBar']!.single),
          ),
          'AppBar ($code)',
        );

        final renderedSections = tester
            .widgetList<QfSectionLabel>(find.byType(QfSectionLabel))
            .map((label) => label.text)
            .toList();
        expect(renderedSections, labels['sections']);

        for (final section in labels['sections']!) {
          expectSectionSingleLine(section, code);
        }

        for (final trailing in labels['sectionTrailings']!) {
          expectSingleLine(
            find.text(trailing),
            'Trailing "$trailing" ($code)',
            forbidEllipsis: false,
          );
        }

        for (final row in labels['rows']!) {
          expectSingleLine(
            find.descendant(
              of: find.byType(QfSurfaceCard),
              matching: find.text(row),
            ),
            'Row "$row" ($code)',
          );
        }

        for (final subtitle in labels['subtitles']!) {
          expectSingleLine(
            find.descendant(
              of: find.byType(QfSurfaceCard),
              matching: find.text(subtitle),
            ),
            'Subtitle "$subtitle" ($code)',
          );
        }

        for (final value in labels['values']!) {
          expectSingleLine(
            find.descendant(
              of: find.byType(QfSurfaceCard),
              matching: find.text(value),
            ),
            'Value "$value" ($code)',
            forbidEllipsis: false,
          );
        }

        await tester.tap(find.text(labels['pickerTrigger']!.single));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        for (final option in labels['pickerLabels']!) {
          expectSingleLine(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(option),
            ),
            'Picker "$option" ($code)',
          );
        }

        for (final desc in labels['pickerDescriptions']!) {
          expectSingleLine(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.text(desc),
            ),
            'Picker desc "$desc" ($code)',
          );
        }

        await tester.tap(find.byTooltip(labels['closeTooltip']!.single));
        await tester.pumpAndSettle();

        await pumpPage(
          tester,
          stubBloc(
            const AdhanState(
              isLoading: false,
              audioAvailable: false,
              needsExactAlarm: false,
              settings: AdhanSettings(enabled: true),
            ),
          ),
          physicalSize: const Size(960, 4800),
          textScale: 1.3,
          locale: locale,
        );
        expect(tester.takeException(), isNull);

        expectSingleLine(
          find.descendant(
            of: find.byType(QfSurfaceCard),
            matching: find.text(labels['unavailableSubtitle']!.single),
          ),
          'Audio unavailable subtitle ($code)',
        );
      }
    },
  );
}
