import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/chips/qf_pill.dart';
import 'package:qurafy_app/features/share_card/presentation/bloc/share_card_tool_settings_cubit.dart';
import 'package:qurafy_app/features/share_card/presentation/bloc/share_card_tool_settings_state.dart';
import 'package:qurafy_app/features/share_card/presentation/pages/share_card_page.dart';
import 'package:qurafy_app/features/share_card/presentation/pages/share_card_session_page.dart';
import 'package:qurafy_app/features/share_card/presentation/share_card_data.dart';
import 'package:qurafy_app/features/share_card/presentation/widgets/cards/session/share_card_session_parts.dart';
import 'package:qurafy_app/features/share_card/presentation/widgets/cards/share_card_preview.dart';
import 'package:qurafy_app/features/share_card/presentation/widgets/controls/share_card_tool_panel.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';

import '../subscription/helpers/entitlement_test_helpers.dart';

/// Halaman kartu membaca tier dari `EntitlementCubit`; test memakai user Free.
Widget _app(Widget home) => BlocProvider<EntitlementCubit>(
  create: (_) => buildEntitlementCubit(FakeEntitlementRepository()),
  child: MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    home: home,
  ),
);

/// Logo bisa dibungkus [ResizeImage] saat `Image.asset` diberi `cacheWidth`.
bool _isLogoImage(ImageProvider provider) => switch (provider) {
  AssetImage(:final assetName) => assetName == 'assets/logo.png',
  ResizeImage(:final imageProvider) => _isLogoImage(imageProvider),
  _ => false,
};

void main() {
  setUp(
    () => getIt.registerFactory<ShareCardToolSettingsCubit>(
      ShareCardToolSettingsCubit.new,
    ),
  );
  tearDown(getIt.reset);

  testWidgets('halaman kartu ayat tampil dengan alatnya', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const ShareCardPage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Halaman ayat tidak punya alat "Isi" — itu milik layar tilawah.
    expect(find.text('Isi'), findsNothing);
    expect(find.text('Font'), findsOneWidget);
    expect(find.byType(PageView), findsOneWidget);
  });

  testWidgets('halaman kartu tilawah punya alat dan susunannya sendiri', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Tanpa alat Font/Isi: kartu tilawah tidak memuat teks ayat.
    expect(find.text('Font'), findsNothing);
    expect(find.text('Isi'), findsNothing);
    expect(find.text('Warna'), findsOneWidget);
    expect(find.text('Elemen'), findsOneWidget);
  });

  testWidgets('kartu dari ayat asli menyembunyikan pilihan sesi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        ShareCardPage(
          data: ShareCardVerseData.fromVerse(
            surahName: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
            surahNumber: '2',
            verseLabel: '255',
            arabicText: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ',
            translation: 'Allah, tidak ada tuhan selain Dia, Yang Mahahidup.',
            positionLabel: 'Juz 3',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sesi tilawah'), findsNothing);
    expect(find.text('QS. Al-Baqarah · 2:255'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pilihan font ayat mengganti font dan varian teks kartu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const imlaei = 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ';
    const indopak = 'اللّٰهُ لَآ اِلٰهَ اِلَّا هُوَ الْحَىُّ الْقَيُّوْمُ';

    await tester.pumpWidget(
      _app(
        ShareCardPage(
          data: ShareCardVerseData.fromVerse(
            surahName: 'Al-Baqarah',
            surahNameArabic: 'البقرة',
            surahNumber: '2',
            verseLabel: '255',
            arabicText: imlaei,
            arabicTextIndopak: indopak,
            translation: 'Allah, tidak ada tuhan selain Dia, Yang Mahahidup.',
            positionLabel: 'Juz 3',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    RichText arabicNamed(String text) => tester.widget<RichText>(
      find
          .byWidgetPredicate(
            (widget) => widget is RichText && widget.text.toPlainText() == text,
          )
          .first,
    );

    expect(arabicNamed(imlaei).text.style?.fontFamily, 'KFGQPC Uthmanic Hafs');

    await tester.tap(find.text('Font'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('IndoPak'));
    await tester.pumpAndSettle();

    expect(arabicNamed(indopak).text.style?.fontFamily, 'IndoPak Nastaleeq');
    expect(tester.takeException(), isNull);
  });

  testWidgets('latar foto bisa dipilih dan carousel bisa digeser', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const ShareCardPage()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView), const Offset(-260.0, 0.0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Latar'));
    await tester.pumpAndSettle();
    final madinah = find.byKey(const ValueKey(ShareCardBackdrop.madinah));
    await tester.ensureVisible(madinah);
    await tester.tap(madinah);
    await tester.pumpAndSettle();
    expect(find.text('Opasitas foto'), findsOneWidget);
    expect(find.text('Blur foto'), findsOneWidget);
    expect(find.text('Efek cahaya'), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(3));

    await tester.drag(find.byType(Slider).first, const Offset(80.0, 0.0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final zamrud = find.byKey(const ValueKey(ShareCardGradient.zamrud));
    await tester.ensureVisible(zamrud);
    await tester.tap(zamrud);
    await tester.pumpAndSettle();
    expect(find.text('Kepekatan gradien'), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0.0, 400.0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Latar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rasio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('16:9'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Diekspor 1080 × 608 px'), findsOneWidget);
    await tester.tap(find.text('Rasio'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('alat berisi pendek tampil utuh tanpa perlu scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rasio'));
    await tester.pumpAndSettle();

    final position = tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((state) => state.position)
        .firstWhere((position) => position.axis == Axis.vertical);
    expect(position.maxScrollExtent, 0.0);
    expect(find.byType(ShareCardToolPanel), findsOneWidget);
  });

  testWidgets('isi pendek tetap bisa ditarik ke bawah untuk menutup panel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rasio'));
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardToolPanel), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0.0, 120.0),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardToolPanel), findsNothing);
  });

  testWidgets('isi panjang tetap bisa digulir sebelum menutup', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Latar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey(ShareCardBackdrop.madinah)));
    await tester.pumpAndSettle();
    final position = tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .map((state) => state.position)
        .firstWhere((position) => position.axis == Axis.vertical);
    expect(position.maxScrollExtent, greaterThan(0.0));

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0.0, -80.0),
    );
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0.0));
    expect(find.byType(ShareCardToolPanel), findsOneWidget);
  });

  testWidgets('warna huruf dipilih lewat kotak gradasi yang bisa digeser', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Warna'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih warna teks'), findsOneWidget);
    expect(find.text('Rona'), findsNothing);

    final area = find.byKey(const ValueKey('share_card_color_area'));
    expect(area, findsOneWidget);
    await tester.drag(area, const Offset(-40.0, 20.0));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('share_card_hue_bar')),
      const Offset(60.0, 0.0),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('logo Qurafy tidak bisa dimatikan dari panel Elemen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Elemen'));
    await tester.pumpAndSettle();
    final logo = find.widgetWithText(QfPill, 'Logo Qurafy');
    expect(tester.widget<QfPill>(logo).isSelected, isTrue);

    await tester.tap(logo);
    await tester.pumpAndSettle();
    expect(tester.widget<QfPill>(logo).isSelected, isTrue);
  });

  testWidgets('ketuk kartu menutup panel alat dan membesarkan kartu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();
    final stageClosed = tester.getSize(find.byType(PageView)).height;

    await tester.tap(find.text('Latar'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(PageView)).height, lessThan(stageClosed));

    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    expect(find.byType(ShareCardToolPanel), findsNothing);
    expect(
      tester.getSize(find.byType(PageView)).height,
      closeTo(stageClosed, 1.0),
    );
  });

  testWidgets('warna teks tidak mengubah warna tulisan Qurafy', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();
    Color? brandColor() =>
        tester.widget<Text>(find.text('Qurafy').first).style?.color;
    final before = brandColor();

    await tester.tap(find.text('Warna'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('share_card_color_area')),
      const Offset(-40.0, 20.0),
    );
    await tester.pumpAndSettle();

    expect(brandColor(), before);
  });

  testWidgets('memilih foto latar tidak menutup panel alat', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(ShareCardSessionPage(data: kDemoShareCardSession)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Latar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey(ShareCardBackdrop.madinah)));
    await tester.pumpAndSettle();

    expect(find.byType(ShareCardToolPanel), findsOneWidget);
    expect(find.text('Opasitas foto'), findsOneWidget);
  });

  testWidgets(
    'pilih foto menampilkan kontrolnya, pilih tanpa menyembunyikannya',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(ShareCardSessionPage(data: kDemoShareCardSession)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Latar'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey(ShareCardBackdrop.madinah)));
      await tester.pumpAndSettle();
      expect(find.text('Opasitas foto'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey(ShareCardBackdrop.none)));
      await tester.pumpAndSettle();
      expect(find.text('Opasitas foto'), findsNothing);
      expect(find.byType(ShareCardToolPanel), findsOneWidget);
    },
  );

  testWidgets('foto latar tetap tampil di bawah gradien, blur, dan cahaya', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 328.0,
              height: 410.0,
              child: _preview(
                style: ShareCardStyle.kertas,
                subject: ShareCardSubject.session,
                data: kDemoShareCardSession,
                backdrop: ShareCardBackdrop.kaaba,
                backdropOpacity: 0.7,
                backdropBlur: 10.0,
                gradient: ShareCardGradient.zamrud,
                gradientOpacity: 0.4,
                glow: 0.5,
                ratio: ShareCardRatio.feed,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/images/kaaba.jpg',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final backdrop in [
    ShareCardBackdrop.none,
    ShareCardBackdrop.kaaba,
    ShareCardBackdrop.payung,
  ]) {
    testWidgets('semua gaya kartu muat tanpa overflow (${backdrop.label})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final ratio in ShareCardRatio.values) {
        for (final style in ShareCardStyle.values) {
          for (final subject in ShareCardSubject.values) {
            await tester.pumpWidget(
              MaterialApp(
                locale: const Locale('id'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,

                theme: QurafyTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.1)),
                  child: child!,
                ),
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 328.0,
                      height: 410.0,
                      child: _preview(
                        style: style,
                        subject: subject,
                        backdrop: backdrop,
                        ratio: ratio,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${ratio.label} / ${style.name} / ${subject.name}',
            );
          }
        }
      }
    });
  }

  testWidgets('ayat dan terjemahan panjang mengecil, tidak terpotong', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const data = ShareCardVerseData(
      surahName: 'Al-Ahzab',
      surahNameArabic: 'الأحزاب',
      surahNumber: '33',
      verseLabel: '70–72',
      arabicText:
          'يَا أَيُّهَا الَّذِينَ آمَنُوا اتَّقُوا اللَّهَ وَقُولُوا قَوْلًا '
          'سَدِيدًا يُصْلِحْ لَكُمْ أَعْمَالَكُمْ وَيَغْفِرْ لَكُمْ ذُنُوبَكُمْ '
          'وَمَن يُطِعِ اللَّهَ وَرَسُولَهُ فَقَدْ فَازَ فَوْزًا عَظِيمًا '
          'إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ '
          'يَا أَيُّهَا الَّذِينَ آمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا',
      translation:
          'Hai orang-orang yang beriman, bertakwalah kamu kepada Allah dan '
          'katakanlah perkataan yang benar, niscaya Allah memperbaiki bagimu '
          'amalan-amalanmu dan mengampuni bagimu dosa-dosamu. Dan barangsiapa '
          'menaati Allah dan Rasul-Nya, maka sesungguhnya ia telah mendapat '
          'kemenangan yang besar. Sesungguhnya Allah dan malaikat-malaikat-Nya '
          'bershalawat untuk Nabi. Hai orang-orang yang beriman, bershalawatlah '
          'kamu untuk Nabi dan ucapkanlah salam penghormatan kepadanya.',
      positionLabel: 'Juz 22',
      dateLabel: '12 November 2026',
    );

    for (final ratio in ShareCardRatio.values) {
      for (final style in ShareCardStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,

            theme: QurafyTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.1)),
              child: child!,
            ),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 328.0,
                  height: 410.0,
                  child: _preview(
                    style: style,
                    subject: ShareCardSubject.verse,
                    data: data,
                    backdrop: ShareCardBackdrop.forest,
                    ratio: ratio,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${ratio.label} / ${style.name}',
        );
        expect(
          find.byWidgetPredicate(
            (widget) => widget is Image && _isLogoImage(widget.image),
          ),
          findsWidgets,
          reason: '${ratio.label} / ${style.name}: watermark logo hilang',
        );

        final cardRect = tester.getRect(find.byType(ShareCardPreview));
        final allTexts = find.descendant(
          of: find.byType(ShareCardPreview),
          matching: find.byType(RichText),
        );
        if (ratio == ShareCardRatio.feed && style == ShareCardStyle.duaNada) {
          final arabic = allTexts
              .evaluate()
              .map((element) => element.widget as RichText)
              .firstWhere((rich) => rich.text.toPlainText() == data.arabicText);
          expect(
            arabic.text.style?.fontSize ?? 0.0,
            greaterThanOrEqualTo(8.5),
            reason: 'ayat duaNada 4:5 terlalu kecil',
          );
        }
        for (final element in allTexts.evaluate()) {
          final rect = tester.getRect(find.byWidget(element.widget));
          expect(
            rect.bottom,
            lessThanOrEqualTo(cardRect.bottom - 1.0),
            reason: '${ratio.label} / ${style.name}: teks keluar dari kartu',
          );
        }
      }
    }
  });

  testWidgets(
    'ukuran huruf membesar untuk teks pendek, dibatasi untuk teks panjang',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const long = ShareCardVerseData(
        surahName: 'Al-Ahzab',
        surahNameArabic: 'الأحزاب',
        surahNumber: '33',
        verseLabel: '70–72',
        arabicText:
            'يَا أَيُّهَا الَّذِينَ آمَنُوا اتَّقُوا اللَّهَ وَقُولُوا قَوْلًا '
            'سَدِيدًا يُصْلِحْ لَكُمْ أَعْمَالَكُمْ وَيَغْفِرْ لَكُمْ ذُنُوبَكُمْ '
            'وَمَن يُطِعِ اللَّهَ وَرَسُولَهُ فَقَدْ فَازَ فَوْزًا عَظِيمًا '
            'إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ '
            'يَا أَيُّهَا الَّذِينَ آمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا',
        translation:
            'Hai orang-orang yang beriman, bertakwalah kamu kepada Allah dan '
            'katakanlah perkataan yang benar, niscaya Allah memperbaiki bagimu '
            'amalan-amalanmu dan mengampuni bagimu dosa-dosamu. Dan barangsiapa '
            'menaati Allah dan Rasul-Nya, maka sesungguhnya ia telah mendapat '
            'kemenangan yang besar.',
        positionLabel: 'Juz 22',
        dateLabel: '12 November 2026',
      );

      Future<double> arabicSize(ShareCardVerseData data) async {
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: Center(
                child: SizedBox(
                  width: 340.0,
                  height: 604.0,
                  child: _preview(
                    style: ShareCardStyle.kertas,
                    subject: ShareCardSubject.verse,
                    data: data,
                    ratio: ShareCardRatio.story,
                    fontScale: 1.6,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final arabic = tester
            .widgetList<RichText>(find.byType(RichText))
            .firstWhere((rich) => rich.text.toPlainText() == data.arabicText);
        return arabic.text.style?.fontSize ?? 0.0;
      }

      final shortSize = await arabicSize(kDemoShareCardVerse);
      final longSize = await arabicSize(long);

      expect(shortSize, greaterThan(20.0));
      expect(longSize, lessThan(shortSize));
    },
  );

  testWidgets('mihrab 4:5 memakai ukuran teks yang terbaca', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Center(
            child: SizedBox(
              width: 340.0,
              height: 425.0,
              child: _preview(
                style: ShareCardStyle.mihrab,
                subject: ShareCardSubject.verse,
                data: kDemoShareCardVerse,
                ratio: ShareCardRatio.feed,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sizes = <double>[];
    for (final element in find.byType(RichText).evaluate()) {
      final rich = element.widget as RichText;
      if (rich.text.toPlainText().length < 30) continue;
      sizes.add(rich.text.style?.fontSize ?? 0.0);
    }
    expect(sizes, hasLength(2));
    expect(sizes.every((size) => size >= 11.0), isTrue);
    expect(sizes.any((size) => size >= 17.0), isTrue);
  });

  testWidgets('susunan tilawah muat tanpa overflow di semua rasio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final ratio in ShareCardRatio.values) {
      for (final style in ShareCardSessionStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,

            theme: QurafyTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.1)),
              child: child!,
            ),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 328.0,
                  height: 410.0,
                  child: _preview(
                    style: ShareCardStyle.kertas,
                    sessionStyle: style,
                    subject: ShareCardSubject.session,
                    data: kDemoShareCardSession,
                    ratio: ratio,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${ratio.label} / ${style.name}',
        );
      }
    }
  });

  testWidgets('header tilawah tidak overflow pada text scaling besar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 288.0,
              child: ShareCardSessionHeader(
                dateLabel: '12 November 2026',
                brandColor: QurafyColors.light.accent,
                color: QurafyColors.light.ink,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('domain Qurafy tampil sekali di semua template kartu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final style in ShareCardStyle.values) {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 340.0,
                height: 425.0,
                child: _preview(
                  style: style,
                  subject: ShareCardSubject.verse,
                  data: kDemoShareCardVerse,
                  ratio: ShareCardRatio.feed,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(kShareCardDomainLabel),
        findsOneWidget,
        reason: 'kartu ayat ${style.name}',
      );
    }

    for (final style in ShareCardSessionStyle.values) {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 340.0,
                height: 425.0,
                child: _preview(
                  style: ShareCardStyle.kertas,
                  sessionStyle: style,
                  subject: ShareCardSubject.session,
                  data: kDemoShareCardSession,
                  ratio: ShareCardRatio.feed,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(kShareCardDomainLabel),
        findsOneWidget,
        reason: 'kartu tilawah ${style.name}',
      );
    }
  });
}

/// Pratinjau dengan setelan alat yang dipakai test, tanpa mengulang objek
/// setelan di tiap kasus.
ShareCardPreview _preview({
  required ShareCardStyle style,
  required ShareCardSubject subject,
  ShareCardData data = kDemoShareCardVerse,
  ShareCardSessionStyle sessionStyle = ShareCardSessionStyle.ringkas,
  ShareCardRatio ratio = ShareCardRatio.story,
  ShareCardBackdrop backdrop = ShareCardBackdrop.none,
  double backdropOpacity = 0.55,
  double backdropBlur = 0.0,
  ShareCardGradient? gradient,
  double gradientOpacity = 0.5,
  double glow = 0.0,
  double fontScale = 1.0,
}) => ShareCardPreview(
  style: style,
  subject: subject,
  data: data,
  sessionStyle: sessionStyle,
  settings: ShareCardToolSettings(
    ratio: ratio,
    backdrop: backdrop,
    backdropOpacity: backdropOpacity,
    backdropBlur: backdropBlur,
    gradient: gradient,
    gradientOpacity: gradientOpacity,
    glow: glow,
    fontScale: fontScale,
    transparent: false,
  ),
);
