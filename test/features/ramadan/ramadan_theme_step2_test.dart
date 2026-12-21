import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_ornaments.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/core/widgets/avatar/qf_avatar.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/dashboard/home_screen.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_time_model.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_widget.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/usecases/get_milestones_use_case.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/pages/milestone_page.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_unread_count.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_badge_bloc.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_badge_event.dart';
import 'package:qurafy_app/features/notification/presentation/bloc/notification_badge_state.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_bloc.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_event.dart';
import 'package:qurafy_app/features/prayer_time/presentation/bloc/prayer_time_state.dart';
import 'package:qurafy_app/features/quran/presentation/pages/quran_reader_header_delegate.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class _MockGetMilestonesUseCase extends Mock implements GetMilestonesUseCase {}

class _MockPrayerTimeBloc extends MockBloc<PrayerTimeEvent, PrayerTimeState>
    implements PrayerTimeBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockNotificationBadgeBloc
    extends MockBloc<NotificationBadgeEvent, NotificationBadgeState>
    implements NotificationBadgeBloc {}

/// Mengonfigurasi viewport sempit 320dp dengan kepadatan 1.0 dan memulihkannya
/// otomatis setelah pengujian selesai.
void _configureNarrowViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(320.0, 800.0);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Membungkus [home] dengan pola [MaterialApp.builder] yang identik dengan
/// `main.dart`: tanpa background global di belakang Navigator — saat
/// [RamadanPreviewMode] aktif cukup [Theme] dengan [RamadanTheme.themeFor]
/// sehingga setiap rute mendapatkan [RamadanRouteSurface] buram melalui
/// [PageTransitionsTheme]; saat mati merender aplikasi normal langsung.
Widget _buildPreviewShellApp({
  required Widget home,
  String routeName = '/',
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
  EdgeInsets? viewPadding,
  TargetPlatform? platform,
}) {
  final lightTheme = platform == null
      ? QurafyTheme.light
      : QurafyTheme.light.copyWith(platform: platform);
  final darkTheme = platform == null
      ? QurafyTheme.dark
      : QurafyTheme.dark.copyWith(platform: platform);

  return MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: lightTheme,
    darkTheme: darkTheme,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) {
      final mediaQuery = MediaQuery.of(context);
      final effectiveMediaQuery = mediaQuery.copyWith(
        textScaler: TextScaler.linear(textScale),
        padding: viewPadding ?? mediaQuery.padding,
      );
      final scaled = child ?? const SizedBox.shrink();
      return MediaQuery(
        data: effectiveMediaQuery,
        child: ValueListenableBuilder<bool>(
          valueListenable: RamadanPreviewMode.instance,
          builder: (context, isRamadanPreview, _) {
            if (!isRamadanPreview) {
              return scaled;
            }
            return Theme(
              data: RamadanTheme.themeFor(Theme.of(context)),
              child: scaled,
            );
          },
        ),
      );
    },
    home: routeName == '/' ? home : null,
    onGenerateRoute: routeName == '/'
        ? null
        : (_) => MaterialPageRoute<void>(
            settings: RouteSettings(name: routeName),
            builder: (_) => home,
          ),
    onGenerateInitialRoutes: routeName == '/'
        ? null
        : (_) => [
            MaterialPageRoute<void>(
              settings: RouteSettings(name: routeName),
              builder: (_) => home,
            ),
          ],
  );
}

/// Memeriksa batas posisi ornamen atas foreground berada di sisi kiri tepat di
/// bawah area [AppBar] (`left` dekat tepi kiri, `top` >= `topPadding` +
/// [kToolbarHeight]), serta memverifikasi kunci varian apabila
/// [expectedVariant] diberikan.
void _expectTopOrnamentInBounds(
  WidgetTester tester, {
  double viewportWidth = 320.0,
  double topPadding = 0.0,
  RamadanTopOrnamentVariant? expectedVariant,
}) {
  final ornamentFinder = find.byKey(RamadanRouteSurface.topOrnamentKey);
  expect(ornamentFinder, findsOneWidget);
  final rect = tester.getRect(ornamentFinder);
  expect(rect.width, RamadanTheme.topOrnamentWidth);
  expect(rect.height, RamadanTheme.topOrnamentHeight);
  expect(rect.left, greaterThanOrEqualTo(0.0));
  expect(rect.left, lessThanOrEqualTo(40.0));
  expect(rect.right, lessThanOrEqualTo(120.0));
  expect(rect.right, lessThanOrEqualTo(viewportWidth));
  expect(rect.top, greaterThanOrEqualTo(topPadding + kToolbarHeight));
  expect(rect.bottom, lessThanOrEqualTo(topPadding + kToolbarHeight + 80.0));
  expect(
    find.ancestor(of: ornamentFinder, matching: find.byType(IgnorePointer)),
    findsWidgets,
  );
  expect(
    find.ancestor(of: ornamentFinder, matching: find.byType(ExcludeSemantics)),
    findsWidgets,
  );
  expect(
    find.ancestor(of: ornamentFinder, matching: find.byType(RepaintBoundary)),
    findsWidgets,
  );
  if (expectedVariant != null) {
    expect(
      find.byKey(RamadanTopOrnament.keyForVariant(expectedVariant)),
      findsOneWidget,
    );
  }
}

/// Memeriksa lapisan warna dasar buram [RamadanRouteSurface.baseColorKey]
/// terpasang dengan warna `paper` solid sesuai [brightness].
void _expectOpaqueBaseSurface(
  WidgetTester tester, {
  required Brightness brightness,
}) {
  final expectedPaper = brightness == Brightness.dark
      ? QurafyColors.dark.paper
      : QurafyColors.light.paper;
  final baseFinder = find.byKey(RamadanRouteSurface.baseColorKey);
  expect(baseFinder, findsOneWidget);
  final coloredBox = tester.widget<ColoredBox>(baseFinder);
  expect(coloredBox.color, expectedPaper);
  expect(coloredBox.color.a, 1.0);
}

/// Shell uji [HomeScreen] yang dapat berpindah tab, menggulir daftar, menekan
/// tombol, serta membuka dialog dan bottom sheet di bawah tema Ramadan.
class _TestableHomeShell extends StatefulWidget {
  final ScrollController scrollController;
  final VoidCallback onPrimaryTap;
  final VoidCallback onDialogActionTap;
  final VoidCallback onSheetActionTap;

  const _TestableHomeShell({
    required this.scrollController,
    required this.onPrimaryTap,
    required this.onDialogActionTap,
    required this.onSheetActionTap,
  });

  @override
  State<_TestableHomeShell> createState() => _TestableHomeShellState();
}

class _TestableHomeShellState extends State<_TestableHomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return HomeScreen(
      currentIndex: _index,
      onTabSelected: (next) => setState(() => _index = next),
      child: Scaffold(
        appBar: AppBar(title: const Text('Beranda')),
        body: ListView(
          controller: widget.scrollController,
          padding: const EdgeInsets.all(16.0),
          children: [
            const QfSectionLabel('Target hari ini'),
            const SizedBox(height: 8.0),
            QfSectionLabel(
              'Ringkasan bacaan pekan ini',
              onInfo: () {},
              trailing: const Text('7/30'),
            ),
            const SizedBox(height: 12.0),
            ElevatedButton(
              key: const ValueKey('home_primary_action'),
              onPressed: widget.onPrimaryTap,
              child: const Text('Mulai Tilawah'),
            ),
            const SizedBox(height: 8.0),
            OutlinedButton(
              key: const ValueKey('home_open_dialog_action'),
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Konfirmasi'),
                    content: const Text('Lanjutkan bacaan?'),
                    actions: [
                      TextButton(
                        key: const ValueKey('dialog_confirm_button'),
                        onPressed: () {
                          widget.onDialogActionTap();
                          Navigator.of(dialogContext).pop();
                        },
                        child: const Text('Oke'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Buka Dialog'),
            ),
            const SizedBox(height: 8.0),
            OutlinedButton(
              key: const ValueKey('home_open_sheet_action'),
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  builder: (sheetContext) => SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: ElevatedButton(
                        key: const ValueKey('sheet_confirm_button'),
                        onPressed: () {
                          widget.onSheetActionTap();
                          Navigator.of(sheetContext).pop();
                        },
                        child: const Text('Tutup Sheet'),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Buka Sheet'),
            ),
            for (var i = 0; i < 18; i++)
              ListTile(
                key: ValueKey('home_list_item_$i'),
                title: Text('Jadwal Hari ${i + 1}'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Layar sederhana bergaya Reader/Planner dengan [AppBar], [QfSectionLabel],
/// daftar gulir, dan tombol aksi untuk memverifikasi ketenangan halaman padat.
class _SimpleReaderPlannerPage extends StatelessWidget {
  final ScrollController scrollController;
  final VoidCallback onCompleteTap;
  final VoidCallback onHeaderActionTap;
  final VoidCallback? onBackTap;

  const _SimpleReaderPlannerPage({
    required this.scrollController,
    required this.onCompleteTap,
    required this.onHeaderActionTap,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('reader_back_action'),
          onPressed: onBackTap ?? () {},
          icon: const Icon(LucideIcons.chevronLeft),
        ),
        title: const Text('Al-Baqarah · Juz 1'),
        actions: [
          IconButton(
            key: const ValueKey('reader_header_action'),
            onPressed: onHeaderActionTap,
            icon: const Icon(LucideIcons.slidersHorizontal),
          ),
        ],
      ),
      body: ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(16.0),
        children: [
          const QfSectionLabel(
            'Porsi bacaan hari ini',
            trailing: Text('4 hal'),
          ),
          const SizedBox(height: 12.0),
          ElevatedButton(
            key: const ValueKey('reader_complete_button'),
            onPressed: onCompleteTap,
            child: const Text('Tandai Selesai'),
          ),
          const SizedBox(height: 12.0),
          for (var i = 1; i <= 16; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10.0),
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border.all(color: colors.edgeSoft),
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Text('Ayat ke-$i · Bacaan harian terencana'),
            ),
        ],
      ),
    );
  }
}

void main() {
  setUp(() {
    RamadanPreviewMode.instance.reset();
  });

  tearDown(() {
    RamadanPreviewMode.instance.reset();
  });

  group('RamadanThemeMarker & latar transparan RamadanTheme.themeFor', () {
    test('tema standar tidak membawa RamadanThemeMarker', () {
      expect(RamadanThemeMarker.isActiveTheme(QurafyTheme.light), isFalse);
      expect(RamadanThemeMarker.isActiveTheme(QurafyTheme.dark), isFalse);
    });

    test('themeFor menyematkan RamadanThemeMarker dengan Scaffold/AppBar transparan sementara permukaan kartu tetap buram dan idempoten', () {
      for (final base in [QurafyTheme.light, QurafyTheme.dark]) {
        final themed = RamadanTheme.themeFor(base);
        final reThemed = RamadanTheme.themeFor(themed);
        final expectedColors = base.brightness == Brightness.dark
            ? QurafyColors.dark
            : QurafyColors.light;

        expect(RamadanThemeMarker.isActiveTheme(themed), isTrue);
        expect(RamadanThemeMarker.isActiveTheme(reThemed), isTrue);
        expect(themed.scaffoldBackgroundColor, Colors.transparent);
        expect(themed.colorScheme.surface, expectedColors.surface);
        expect(themed.appBarTheme.backgroundColor, Colors.transparent);
        expect(themed.appBarTheme.actionsPadding, isNull);
        expect(base.appBarTheme.actionsPadding, isNull);
        expect(themed.appBarTheme.shape, isA<Border>());
        expect(
          (themed.appBarTheme.shape as Border).bottom.width,
          greaterThan(0.0),
        );
        expect(themed.appBarTheme.elevation, 0.0);
        expect(themed.appBarTheme.titleTextStyle?.fontSize, 18.0);
        expect(themed.cardTheme.color, expectedColors.surface);
        expect(themed.cardTheme.elevation, 0.0);
        expect(themed.dividerTheme.color, isNotNull);
        expect(
          themed.elevatedButtonTheme.style?.backgroundColor?.resolve({}),
          expectedColors.accent,
        );
        expect(
          themed.elevatedButtonTheme.style?.foregroundColor?.resolve({}),
          expectedColors.onAccent,
        );
      }
    });
  });

  group('Bukti piksel RamadanRouteSurface di belakang kartu buram & ornamen atas', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'pola & ornamen atas tampil di area latar negatif ${brightness.name}, kartu buram murni tanpa pola, dan hilang total saat preview nonaktif',
        (tester) async {
          _configureNarrowViewport(tester);

          final captureKey = GlobalKey();
          final basePaper = brightness == Brightness.dark
              ? QurafyColors.dark.paper
              : QurafyColors.light.paper;
          final cardSurface = brightness == Brightness.dark
              ? QurafyColors.dark.surface
              : Colors.white;

          Future<({int diffPixels, int maxDelta})> inspectRegion({
            required Rect region,
            required Color expectedColor,
          }) async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(captureKey),
            );
            final ({Uint8List rgba, int width}) frame = (await tester.runAsync(
              () async {
                final image = await boundary.toImage(pixelRatio: 1.0);
                try {
                  final byteData = await image.toByteData(
                    format: ui.ImageByteFormat.rawRgba,
                  );
                  return (
                    rgba: byteData!.buffer.asUint8List(),
                    width: image.width,
                  );
                } finally {
                  image.dispose();
                }
              },
            ))!;

            final expectedR = (expectedColor.r * 255.0).round();
            final expectedG = (expectedColor.g * 255.0).round();
            final expectedB = (expectedColor.b * 255.0).round();

            final left = region.left.floor();
            final right = region.right.floor();
            final top = region.top.floor();
            final bottom = region.bottom.floor();

            var diffPixels = 0;
            var maxDelta = 0;
            for (var y = top; y < bottom; y++) {
              for (var x = left; x < right; x++) {
                final idx = (y * frame.width + x) * 4;
                final dr = (frame.rgba[idx] - expectedR).abs();
                final dg = (frame.rgba[idx + 1] - expectedG).abs();
                final db = (frame.rgba[idx + 2] - expectedB).abs();
                final pixelDelta = dr > dg
                    ? (dr > db ? dr : db)
                    : (dg > db ? dg : db);
                if (pixelDelta > 0) {
                  diffPixels++;
                  if (pixelDelta > maxDelta) {
                    maxDelta = pixelDelta;
                  }
                }
              }
            }
            return (diffPixels: diffPixels, maxDelta: maxDelta);
          }

          await tester.pumpWidget(
            RepaintBoundary(
              key: captureKey,
              child: _buildPreviewShellApp(
                routeName: AppRouter.planPath,
                brightness: brightness,
                home: Builder(
                  builder: (context) => Scaffold(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    body: Stack(
                      children: [
                        Positioned(
                          left: 24.0,
                          top: 140.0,
                          width: 272.0,
                          height: 180.0,
                          child: QfSurfaceCard(
                            color: cardSurface,
                            shadow: const [],
                            border: Border.all(
                              color: Colors.transparent,
                              width: 0.0,
                            ),
                            radius: 0.0,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          const cardInterior = Rect.fromLTWH(40.0, 160.0, 240.0, 140.0);
          const emptyBackgroundArea = Rect.fromLTWH(20.0, 380.0, 280.0, 360.0);
          const topOrnamentArea = Rect.fromLTWH(
            RamadanTheme.topOrnamentLeftInset,
            RamadanTheme.topOrnamentTopOffset,
            RamadanTheme.topOrnamentWidth,
            RamadanTheme.topOrnamentHeight,
          );

          final bgOffBefore = await inspectRegion(
            region: emptyBackgroundArea,
            expectedColor: basePaper,
          );
          final cardOffBefore = await inspectRegion(
            region: cardInterior,
            expectedColor: cardSurface,
          );
          final topOffBefore = await inspectRegion(
            region: topOrnamentArea,
            expectedColor: basePaper,
          );
          expect(bgOffBefore.diffPixels, 0);
          expect(cardOffBefore.diffPixels, 0);
          expect(topOffBefore.diffPixels, 0);
          expect(find.byKey(RamadanRouteSurface.baseColorKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          _expectOpaqueBaseSurface(tester, brightness: brightness);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.planner,
          );

          final bgOn = await inspectRegion(
            region: emptyBackgroundArea,
            expectedColor: basePaper,
          );
          final cardOn = await inspectRegion(
            region: cardInterior,
            expectedColor: cardSurface,
          );
          final topOn = await inspectRegion(
            region: topOrnamentArea,
            expectedColor: basePaper,
          );
          expect(bgOn.diffPixels, greaterThan(400));
          expect(bgOn.maxDelta, greaterThanOrEqualTo(4));
          expect(cardOn.diffPixels, 0);
          expect(cardOn.maxDelta, 0);
          expect(topOn.diffPixels, greaterThan(100));
          expect(topOn.maxDelta, greaterThanOrEqualTo(12));

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();

          final bgOffAfter = await inspectRegion(
            region: emptyBackgroundArea,
            expectedColor: basePaper,
          );
          final cardOffAfter = await inspectRegion(
            region: cardInterior,
            expectedColor: cardSurface,
          );
          final topOffAfter = await inspectRegion(
            region: topOrnamentArea,
            expectedColor: basePaper,
          );
          expect(bgOffAfter.diffPixels, 0);
          expect(cardOffAfter.diffPixels, 0);
          expect(topOffAfter.diffPixels, 0);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'ornamen atas dirender utuh di FOREGROUND di atas konten buram penuh pada ${brightness.name} (bukan sliver) dan menghilang saat preview mati',
        (tester) async {
          _configureNarrowViewport(tester);

          final captureKey = GlobalKey();
          final opaqueColor = brightness == Brightness.dark
              ? QurafyColors.dark.surface
              : Colors.white;
          const safeTop = 24.0;

          Future<({int diffPixels, int maxDelta})> inspectRegion({
            required Rect region,
            required Color expectedColor,
          }) async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(captureKey),
            );
            final ({Uint8List rgba, int width}) frame = (await tester.runAsync(
              () async {
                final image = await boundary.toImage(pixelRatio: 1.0);
                try {
                  final byteData = await image.toByteData(
                    format: ui.ImageByteFormat.rawRgba,
                  );
                  return (
                    rgba: byteData!.buffer.asUint8List(),
                    width: image.width,
                  );
                } finally {
                  image.dispose();
                }
              },
            ))!;

            final expectedR = (expectedColor.r * 255.0).round();
            final expectedG = (expectedColor.g * 255.0).round();
            final expectedB = (expectedColor.b * 255.0).round();

            var diffPixels = 0;
            var maxDelta = 0;
            for (var y = region.top.floor(); y < region.bottom.floor(); y++) {
              for (var x = region.left.floor(); x < region.right.floor(); x++) {
                final idx = (y * frame.width + x) * 4;
                final dr = (frame.rgba[idx] - expectedR).abs();
                final dg = (frame.rgba[idx + 1] - expectedG).abs();
                final db = (frame.rgba[idx + 2] - expectedB).abs();
                final pixelDelta = dr > dg
                    ? (dr > db ? dr : db)
                    : (dg > db ? dg : db);
                if (pixelDelta > 0) {
                  diffPixels++;
                  if (pixelDelta > maxDelta) {
                    maxDelta = pixelDelta;
                  }
                }
              }
            }
            return (diffPixels: diffPixels, maxDelta: maxDelta);
          }

          await tester.pumpWidget(
            RepaintBoundary(
              key: captureKey,
              child: _buildPreviewShellApp(
                routeName: AppRouter.milestonesPath,
                brightness: brightness,
                viewPadding: const EdgeInsets.only(top: safeTop),
                home: Scaffold(
                  backgroundColor: opaqueColor,
                  body: ColoredBox(
                    color: opaqueColor,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            topPadding: safeTop,
            expectedVariant: RamadanTopOrnamentVariant.milestone,
          );
          final ornamentRect = tester.getRect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
          );
          final leftHalf = Rect.fromLTWH(
            ornamentRect.left,
            ornamentRect.top,
            ornamentRect.width * 0.5,
            ornamentRect.height,
          );
          final rightHalf = Rect.fromLTWH(
            ornamentRect.left + ornamentRect.width * 0.5,
            ornamentRect.top,
            ornamentRect.width * 0.5,
            ornamentRect.height,
          );

          final fullCluster = await inspectRegion(
            region: ornamentRect,
            expectedColor: opaqueColor,
          );
          final leftCluster = await inspectRegion(
            region: leftHalf,
            expectedColor: opaqueColor,
          );
          final rightCluster = await inspectRegion(
            region: rightHalf,
            expectedColor: opaqueColor,
          );
          final bodyBelow = await inspectRegion(
            region: const Rect.fromLTWH(40.0, 200.0, 240.0, 200.0),
            expectedColor: opaqueColor,
          );

          expect(fullCluster.diffPixels, greaterThan(120));
          expect(fullCluster.maxDelta, greaterThanOrEqualTo(18));
          expect(leftCluster.diffPixels, greaterThan(35));
          expect(rightCluster.diffPixels, greaterThan(45));
          expect(bodyBelow.diffPixels, 0);

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();

          final afterOff = await inspectRegion(
            region: ornamentRect,
            expectedColor: opaqueColor,
          );
          expect(afterOff.diffPixels, 0);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('HomePrayerSliverAppBar dengan ornamen RamadanLanternCluster', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'RamadanLanternCluster tampil di tajuk Home saat preview aktif, hilang saat mati, dan bebas overflow pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);

          final prayerBloc = _MockPrayerTimeBloc();
          final authBloc = _MockAuthBloc();
          final badgeBloc = _MockNotificationBadgeBloc();
          final scrollController = ScrollController();

          final now = DateTime(2027, 2, 15, 12, 0);
          final schedule = PrayerSchedule(
            locationName: 'Jakarta, ID',
            subuh: DateTime(2027, 2, 15, 4, 38),
            terbit: DateTime(2027, 2, 15, 5, 55),
            dzuhur: DateTime(2027, 2, 15, 12, 6),
            ashar: DateTime(2027, 2, 15, 15, 18),
            maghrib: DateTime(2027, 2, 15, 18, 12),
            isya: DateTime(2027, 2, 15, 19, 25),
            nextPrayer: PrayerType.ashar,
            nextPrayerName: 'Ashar',
            nextPrayerTime: DateTime(2027, 2, 15, 15, 18),
            timeRemainingToNext: const Duration(hours: 3, minutes: 12),
          );

          when(
            () => prayerBloc.state,
          ).thenReturn(PrayerTimeLoaded(schedule: schedule, lastUpdated: now));
          when(() => authBloc.state).thenReturn(
            const Authenticated(
              user: User(
                id: 'u-1',
                firebaseUid: 'fb-1',
                name: 'Ahmad',
                email: 'ahmad@qurafy.app',
              ),
            ),
          );
          when(() => badgeBloc.state).thenReturn(
            const NotificationBadgeState(
              unreadCount: NotificationUnreadCount(total: 2),
            ),
          );

          addTearDown(() async {
            scrollController.dispose();
            await prayerBloc.close();
            await authBloc.close();
            await badgeBloc.close();
          });

          await tester.pumpWidget(
            MultiBlocProvider(
              providers: [
                BlocProvider<PrayerTimeBloc>.value(value: prayerBloc),
                BlocProvider<AuthBloc>.value(value: authBloc),
                BlocProvider<NotificationBadgeBloc>.value(value: badgeBloc),
              ],
              child: _buildPreviewShellApp(
                brightness: brightness,
                home: Scaffold(
                  body: CustomScrollView(
                    controller: scrollController,
                    slivers: const [
                      HomePrayerSliverAppBar(showGreeting: true),
                      SliverToBoxAdapter(child: SizedBox(height: 1200.0)),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(RamadanLanternCluster.clusterKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          final bellRectOff = tester.getRect(find.byIcon(LucideIcons.bell));
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          final scaffoldCtx = tester.element(find.byType(Scaffold));
          expect(
            Theme.of(scaffoldCtx).scaffoldBackgroundColor,
            Colors.transparent,
          );
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsOneWidget);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(RamadanTopOrnamentVariant.home),
            ),
            findsNothing,
          );
          final bellRectOn = tester.getRect(find.byIcon(LucideIcons.bell));
          expect(bellRectOn, bellRectOff);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byType(HomePrayerSliverAppBar),
              matching: find.byKey(RamadanLanternCluster.clusterKey),
            ),
            findsOneWidget,
          );
          expect(find.text('Jakarta, ID'), findsOneWidget);
          expect(find.text('Ahmad'), findsOneWidget);
          expect(tester.takeException(), isNull);

          scrollController.jumpTo(260.0);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          scrollController.jumpTo(0.0);
          await tester.pumpAndSettle();
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsOneWidget);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('HomeScreen shell, QfSectionLabel polos, dan navigasi Ramadan', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'tanpa overlay global, QfSectionLabel tetap polos, satu RamadanBrandMark mengikuti tab aktif, latar tetap putih/gelap default, dan interaksi aman pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);

          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);
          var primaryTaps = 0;
          var dialogTaps = 0;
          var sheetTaps = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              brightness: brightness,
              home: _TestableHomeShell(
                scrollController: scrollController,
                onPrimaryTap: () => primaryTaps++,
                onDialogActionTap: () => dialogTaps++,
                onSheetActionTap: () => sheetTaps++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          expect(find.byKey(RamadanBrandMark.markKey), findsNothing);
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsNothing);
          expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);
          expect(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
            findsNothing,
          );
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          final expectedPaper = brightness == Brightness.dark
              ? const Color(0xFF0A0A0A)
              : const Color(0xFFFAFAFA);
          final expectedSurface = brightness == Brightness.dark
              ? const Color(0xFF171717)
              : const Color(0xFFFFFFFF);
          final homeCtx = tester.element(find.byType(HomeScreen));
          expect(homeCtx.colors.paper, expectedPaper);
          expect(homeCtx.colors.surface, expectedSurface);
          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          final patternFinder = find.byKey(RamadanRouteSurface.patternKey);
          expect(patternFinder, findsOneWidget);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(RamadanTopOrnamentVariant.home),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: patternFinder,
              matching: find.byType(CustomPaint),
            ),
            findsOneWidget,
          );
          expect(
            find.ancestor(
              of: patternFinder,
              matching: find.byType(IgnorePointer),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: patternFinder,
              matching: find.byType(ExcludeSemantics),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: patternFinder,
              matching: find.byType(RepaintBoundary),
            ),
            findsWidgets,
          );
          final patternRect = tester.getRect(patternFinder);
          expect(patternRect.size, const Size(320.0, 800.0));
          expect(
            find.descendant(
              of: find.byType(QfSectionLabel),
              matching: find.byType(RamadanBrandMark),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byType(QfSectionLabel),
              matching: find.byType(RamadanLanternStarAccent),
            ),
            findsNothing,
          );
          expect(find.byType(RamadanBrandMark), findsOneWidget);
          expect(find.byKey(RamadanBrandMark.markKey), findsOneWidget);
          expect(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
            findsOneWidget,
          );

          final accentBefore = tester.getCenter(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
          );
          await tester.tap(find.byIcon(LucideIcons.target));
          await tester.pumpAndSettle();
          final accentAfterPlan = tester.getCenter(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
          );
          expect(accentAfterPlan.dx, greaterThan(accentBefore.dx));

          await tester.tap(find.byType(QfAvatar));
          await tester.pumpAndSettle();
          final accentAfterAccount = tester.getCenter(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
          );
          expect(accentAfterAccount.dx, greaterThan(accentAfterPlan.dx));

          await tester.tap(find.byKey(const ValueKey('home_primary_action')));
          await tester.pumpAndSettle();
          expect(primaryTaps, 1);

          await tester.tap(
            find.byKey(const ValueKey('home_open_dialog_action')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('dialog_confirm_button')));
          await tester.pumpAndSettle();
          expect(dialogTaps, 1);

          await tester.tap(
            find.byKey(const ValueKey('home_open_sheet_action')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('sheet_confirm_button')));
          await tester.pumpAndSettle();
          expect(sheetTaps, 1);

          await tester.drag(find.byType(ListView), const Offset(0.0, -320.0));
          await tester.pumpAndSettle();
          expect(scrollController.offset, greaterThan(0.0));
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();

          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(find.byType(RamadanBrandMark), findsNothing);
          expect(find.byKey(RamadanBrandMark.markKey), findsNothing);
          expect(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('MilestonePage dengan tema Ramadan preview pada 320dp + textScale 1.3', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'MilestonePage tetap tenang tanpa overlay maupun ornamen QfSectionLabel dan bebas overflow pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          final useCase = _MockGetMilestonesUseCase();
          final cubit = MilestoneCubit(useCase);
          addTearDown(cubit.close);

          const progress = MilestoneProgress(
            juzCompleted: 5,
            schedulesCompleted: 12,
            khatamCount: 1,
            longestStreakDays: 14,
            specialUnlocked: [SpecialMilestone(code: 'ramadan_presence_2027')],
          );
          when(() => useCase(const NoParams()))
              .thenAnswer((_) async => const Right(progress));

          await tester.pumpWidget(
            BlocProvider<MilestoneCubit>.value(
              value: cubit,
              child: _buildPreviewShellApp(
                routeName: AppRouter.milestonesPath,
                brightness: brightness,
                home: const MilestonePage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          _expectOpaqueBaseSurface(tester, brightness: brightness);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.milestone,
          );
          final milestoneOrnamentRect = tester.getRect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
          );
          final milestoneAppBarRect = tester.getRect(find.byType(AppBar));
          expect(milestoneOrnamentRect.overlaps(milestoneAppBarRect), isFalse);
          expect(
            milestoneOrnamentRect.top,
            greaterThanOrEqualTo(milestoneAppBarRect.bottom),
          );
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsNothing);
          expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);
          expect(
            find.descendant(
              of: find.byType(QfSectionLabel),
              matching: find.byType(RamadanBrandMark),
            ),
            findsNothing,
          );

          await tester.scrollUntilVisible(
            find.text('Anggota Pro'),
            300.0,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          expect(find.text('Koleksi Langka'), findsOneWidget);
          expect(find.text('Anggota Pro'), findsOneWidget);
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Reader/Planner & Pengaturan dengan tema Ramadan pada 320dp + textScale 1.3', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'Reader/Planner menampilkan latar & ornamen atas tanpa ornamen section, tombol & scroll mulus pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester);

          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);
          var completed = 0;
          var headerActionTaps = 0;
          var backTaps = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              routeName: AppRouter.quranReaderPath,
              brightness: brightness,
              home: _SimpleReaderPlannerPage(
                scrollController: scrollController,
                onCompleteTap: () => completed++,
                onHeaderActionTap: () => headerActionTaps++,
                onBackTap: () => backTaps++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final readerActionRectOff = tester.getRect(
            find.byKey(const ValueKey('reader_header_action')),
          );
          final readerBackRectOff = tester.getRect(
            find.byKey(const ValueKey('reader_back_action')),
          );

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          _expectOpaqueBaseSurface(tester, brightness: brightness);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.reader,
          );
          final readerActionRectOn = tester.getRect(
            find.byKey(const ValueKey('reader_header_action')),
          );
          final readerBackRectOn = tester.getRect(
            find.byKey(const ValueKey('reader_back_action')),
          );
          final readerTitleRectOn = tester.getRect(
            find.text('Al-Baqarah · Juz 1'),
          );
          final readerAppBarRect = tester.getRect(find.byType(AppBar));
          final topOrnamentRect = tester.getRect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
          );
          expect(readerActionRectOn, readerActionRectOff);
          expect(readerBackRectOn, readerBackRectOff);
          expect(topOrnamentRect.overlaps(readerAppBarRect), isFalse);
          expect(topOrnamentRect.overlaps(readerActionRectOn), isFalse);
          expect(topOrnamentRect.overlaps(readerBackRectOn), isFalse);
          expect(topOrnamentRect.overlaps(readerTitleRectOn), isFalse);
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          expect(find.byType(RamadanBrandMark), findsNothing);
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsNothing);
          expect(find.byKey(RamadanLanternStarAccent.accentKey), findsNothing);
          expect(
            find.descendant(
              of: find.byType(QfSectionLabel),
              matching: find.byType(RamadanBrandMark),
            ),
            findsNothing,
          );

          await tester.tap(find.byKey(const ValueKey('reader_back_action')));
          await tester.pumpAndSettle();
          expect(backTaps, 1);

          await tester.tap(find.byKey(const ValueKey('reader_header_action')));
          await tester.pumpAndSettle();
          expect(headerActionTaps, 1);

          await tester.tap(
            find.byKey(const ValueKey('reader_complete_button')),
          );
          await tester.pumpAndSettle();
          expect(completed, 1);

          await tester.drag(find.byType(ListView), const Offset(0.0, -300.0));
          await tester.pumpAndSettle();
          expect(scrollController.offset, greaterThan(0.0));
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'QuranReaderHeaderDelegate mempertahankan posisi ikon tajwid & preferensi tanpa bergeser, tidak bertabrakan dengan ornamen atas kiri, keduanya bisa di-tap, dan bebas overflow pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);

          var tajweedTaps = 0;
          var prefsTaps = 0;
          var backTaps = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              routeName: AppRouter.quranReaderPath,
              brightness: brightness,
              home: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: QuranReaderHeaderDelegate(
                        surahName: 'Al-Baqarah',
                        statusBarHeight: 0.0,
                        onBackPressed: () => backTaps++,
                        onTajweedInfoPressed: () => tajweedTaps++,
                        onPreferencesPressed: () => prefsTaps++,
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 800.0)),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final prefsButton = find.byIcon(LucideIcons.slidersHorizontal);
          final tajweedButton = find.byIcon(LucideIcons.info);
          final backButton = find.byIcon(LucideIcons.chevronLeft);
          final titleFinder = find.text('Al-Baqarah');
          final prefsRectOff = tester.getRect(prefsButton);
          final tajweedRectOff = tester.getRect(tajweedButton);
          final backRectOff = tester.getRect(backButton);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.reader,
          );
          final ornamentRect = tester.getRect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
          );
          final prefsRectOn = tester.getRect(prefsButton);
          final tajweedRectOn = tester.getRect(tajweedButton);
          final backRectOn = tester.getRect(backButton);
          final titleRectOn = tester.getRect(titleFinder);
          expect(prefsRectOn, prefsRectOff);
          expect(tajweedRectOn, tajweedRectOff);
          expect(backRectOn, backRectOff);
          expect(ornamentRect.overlaps(prefsRectOn), isFalse);
          expect(ornamentRect.overlaps(tajweedRectOn), isFalse);
          expect(ornamentRect.overlaps(backRectOn), isFalse);
          expect(ornamentRect.overlaps(titleRectOn), isFalse);

          await tester.tap(backButton);
          await tester.pumpAndSettle();
          expect(backTaps, 1);

          await tester.tap(tajweedButton);
          await tester.pumpAndSettle();
          expect(tajweedTaps, 1);

          await tester.tap(prefsButton);
          await tester.pumpAndSettle();
          expect(prefsTaps, 1);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'AppBar gaya Khatam Planner dengan judul 2 baris dan 3 ikon aksi mempertahankan posisi normal tanpa geser, tidak overlap ornamen kiri, bebas overflow & dapat di-tap pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);

          var calendarTaps = 0;
          var archiveTaps = 0;
          var menuSelected = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              routeName: AppRouter.planPath,
              brightness: brightness,
              home: Builder(
                builder: (context) => Scaffold(
                  appBar: AppBar(
                    centerTitle: false,
                    title: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Khatam Planner',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.typography.heading.copyWith(
                            fontWeight: FontWeight.bold,
                            color: context.colors.ink,
                          ),
                        ),
                        Text(
                          'Khatam Ramadan 1448 H',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.typography.caption.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      IconButton(
                        key: const ValueKey('planner_calendar_action'),
                        onPressed: () => calendarTaps++,
                        icon: const Icon(LucideIcons.calendarDays, size: 16.0),
                      ),
                      IconButton(
                        key: const ValueKey('planner_archive_action'),
                        onPressed: () => archiveTaps++,
                        icon: const Icon(LucideIcons.archive, size: 16.0),
                      ),
                      PopupMenuButton<String>(
                        key: const ValueKey('planner_more_action'),
                        onSelected: (_) => menuSelected++,
                        icon: const Icon(LucideIcons.moreVertical, size: 16.0),
                        itemBuilder: (_) => const [
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Text('Ubah Target'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  body: const SizedBox.expand(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final calendarButton = find.byKey(
            const ValueKey('planner_calendar_action'),
          );
          final archiveButton = find.byKey(
            const ValueKey('planner_archive_action'),
          );
          final moreButton = find.byKey(const ValueKey('planner_more_action'));
          final calendarRectOff = tester.getRect(calendarButton);
          final archiveRectOff = tester.getRect(archiveButton);
          final moreRectOff = tester.getRect(moreButton);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.planner,
          );
          final ornamentRect = tester.getRect(
            find.byKey(RamadanRouteSurface.topOrnamentKey),
          );
          final appBarRect = tester.getRect(find.byType(AppBar));
          final titleRect = tester.getRect(find.text('Khatam Planner'));
          final calendarRectOn = tester.getRect(calendarButton);
          final archiveRectOn = tester.getRect(archiveButton);
          final moreRectOn = tester.getRect(moreButton);
          expect(calendarRectOn, calendarRectOff);
          expect(archiveRectOn, archiveRectOff);
          expect(moreRectOn, moreRectOff);
          expect(ornamentRect.overlaps(appBarRect), isFalse);
          expect(ornamentRect.overlaps(titleRect), isFalse);
          expect(ornamentRect.overlaps(calendarRectOn), isFalse);
          expect(ornamentRect.overlaps(archiveRectOn), isFalse);
          expect(ornamentRect.overlaps(moreRectOn), isFalse);
          expect(tester.takeException(), isNull);

          await tester.tap(calendarButton);
          await tester.pumpAndSettle();
          expect(calendarTaps, 1);

          await tester.tap(archiveButton);
          await tester.pumpAndSettle();
          expect(archiveTaps, 1);

          await tester.tap(moreButton);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Ubah Target'));
          await tester.pumpAndSettle();
          expect(menuSelected, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Varian ornamen top berbeda per halaman (bukti piksel & kunci)', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'enam varian RamadanTopOrnament menggambar komposisi piksel berbeda satu sama lain pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester);
          final basePaper = brightness == Brightness.dark
              ? QurafyColors.dark.paper
              : QurafyColors.light.paper;
          final expectedR = (basePaper.r * 255.0).round();
          final expectedG = (basePaper.g * 255.0).round();
          final expectedB = (basePaper.b * 255.0).round();

          final captures = <RamadanTopOrnamentVariant, Uint8List>{};

          for (final variant in RamadanTopOrnamentVariant.values) {
            final captureKey = GlobalKey();
            await tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: brightness == Brightness.dark
                    ? QurafyTheme.dark
                    : QurafyTheme.light,
                home: Center(
                  child: RepaintBoundary(
                    key: captureKey,
                    child: ColoredBox(
                      color: basePaper,
                      child: RamadanTopOrnament(
                        variant: variant,
                        onDarkBackdrop: brightness == Brightness.dark,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              find.byKey(RamadanTopOrnament.keyForVariant(variant)),
              findsOneWidget,
            );
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(captureKey),
            );
            final bytes = (await tester.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 1.0);
              try {
                final byteData = await image.toByteData(
                  format: ui.ImageByteFormat.rawRgba,
                );
                return byteData!.buffer.asUint8List();
              } finally {
                image.dispose();
              }
            }))!;

            var paintedPixels = 0;
            for (var i = 0; i < bytes.length; i += 4) {
              if ((bytes[i] - expectedR).abs() > 8 ||
                  (bytes[i + 1] - expectedG).abs() > 8 ||
                  (bytes[i + 2] - expectedB).abs() > 8) {
                paintedPixels++;
              }
            }
            expect(paintedPixels, greaterThan(40));
            captures[variant] = bytes;
          }

          final variants = RamadanTopOrnamentVariant.values;
          for (var i = 0; i < variants.length; i++) {
            for (var j = i + 1; j < variants.length; j++) {
              final a = captures[variants[i]]!;
              final b = captures[variants[j]]!;
              var diffs = 0;
              for (var k = 0; k < a.length; k += 4) {
                if ((a[k] - b[k]).abs() > 8 ||
                    (a[k + 1] - b[k + 1]).abs() > 8 ||
                    (a[k + 2] - b[k + 2]).abs() > 8) {
                  diffs++;
                }
              }
              expect(
                diffs,
                greaterThan(25),
                reason:
                    'Varian ${variants[i].name} dan ${variants[j].name} harus berbeda secara visual',
              );
            }
          }
        },
      );
    }
  });

  group('Transisi push/pop GoRouter & StatefulShellRoute bebas ghosting', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'StatefulShellRoute IndexedStack merender satu permukaan buram & varian ornamen berbeda di tiap tab (Home/Reader/Planner/Group/Settings) tanpa ornamen ganda pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(false);

          final router = GoRouter(
            initialLocation: AppRouter.dashboardPath,
            routes: [
              StatefulShellRoute.indexedStack(
                pageBuilder: (context, state, navigationShell) =>
                    MaterialPage<void>(
                      key: state.pageKey,
                      name: RamadanRouteSurface.shellHostRouteName,
                      child: HomeScreen(
                        currentIndex: navigationShell.currentIndex,
                        onTabSelected: (index) => navigationShell.goBranch(
                          index,
                          initialLocation:
                              index == navigationShell.currentIndex,
                        ),
                        child: navigationShell,
                      ),
                    ),
                branches: [
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: AppRouter.dashboardPath,
                        pageBuilder: (context, state) => NoTransitionPage(
                          name: AppRouter.dashboardPath,
                          child: AppRouter.ramadanPage(
                            Scaffold(
                              appBar: AppBar(title: const Text('Beranda')),
                              body: const Center(child: Text('TAB_HOME')),
                            ),
                            AppRouter.dashboardPath,
                          ),
                        ),
                      ),
                    ],
                  ),
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: AppRouter.surahPath,
                        pageBuilder: (context, state) => NoTransitionPage(
                          name: AppRouter.surahPath,
                          child: AppRouter.ramadanPage(
                            Scaffold(
                              appBar: AppBar(title: const Text('Surah')),
                              body: const Center(child: Text('TAB_SURAH')),
                            ),
                            AppRouter.surahPath,
                          ),
                        ),
                      ),
                    ],
                  ),
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: AppRouter.planPath,
                        pageBuilder: (context, state) => NoTransitionPage(
                          name: AppRouter.planPath,
                          child: AppRouter.ramadanPage(
                            Scaffold(
                              appBar: AppBar(title: const Text('Rencana')),
                              body: const Center(child: Text('TAB_PLAN')),
                            ),
                            AppRouter.planPath,
                          ),
                        ),
                      ),
                    ],
                  ),
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: AppRouter.khatamGroupListPath,
                        pageBuilder: (context, state) => NoTransitionPage(
                          name: AppRouter.khatamGroupListPath,
                          child: AppRouter.ramadanPage(
                            Scaffold(
                              appBar: AppBar(title: const Text('Bareng')),
                              body: const Center(child: Text('TAB_GROUP')),
                            ),
                            AppRouter.khatamGroupListPath,
                          ),
                        ),
                      ),
                    ],
                  ),
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: AppRouter.settingsPath,
                        pageBuilder: (context, state) => NoTransitionPage(
                          name: AppRouter.settingsPath,
                          child: AppRouter.ramadanPage(
                            Scaffold(
                              appBar: AppBar(title: const Text('Pengaturan')),
                              body: const Center(child: Text('TAB_SETTINGS')),
                            ),
                            AppRouter.settingsPath,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            MaterialApp.router(
              debugShowCheckedModeBanner: false,
              locale: const Locale('id'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: QurafyTheme.light,
              darkTheme: QurafyTheme.dark,
              themeMode: brightness == Brightness.dark
                  ? ThemeMode.dark
                  : ThemeMode.light,
              routerConfig: router,
              builder: (context, child) {
                final mq = MediaQuery.of(context);
                final scaled = MediaQuery(
                  data: mq.copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: child ?? const SizedBox.shrink(),
                );
                return ValueListenableBuilder<bool>(
                  valueListenable: RamadanPreviewMode.instance,
                  builder: (context, isRamadanPreview, _) {
                    if (!isRamadanPreview) return scaled;
                    return Theme(
                      data: RamadanTheme.themeFor(Theme.of(context)),
                      child: scaled,
                    );
                  },
                );
              },
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(RamadanRouteSurface.baseColorKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          final expectedTabs = <(String, RamadanTopOrnamentVariant?)>[
            (AppRouter.dashboardPath, null),
            (AppRouter.surahPath, RamadanTopOrnamentVariant.reader),
            (AppRouter.planPath, RamadanTopOrnamentVariant.planner),
            (AppRouter.khatamGroupListPath, RamadanTopOrnamentVariant.generic),
            (AppRouter.settingsPath, RamadanTopOrnamentVariant.settings),
          ];

          for (final (path, expectedVariant) in expectedTabs) {
            router.go(path);
            await tester.pumpAndSettle();

            _expectOpaqueBaseSurface(tester, brightness: brightness);
            expect(find.byKey(RamadanRouteSurface.patternKey), findsOneWidget);
            if (expectedVariant == null) {
              expect(
                find.byKey(RamadanRouteSurface.topOrnamentKey),
                findsNothing,
              );
              expect(
                find.byKey(
                  RamadanTopOrnament.keyForVariant(
                    RamadanTopOrnamentVariant.home,
                  ),
                ),
                findsNothing,
              );
            } else {
              _expectTopOrnamentInBounds(
                tester,
                viewportWidth: 320.0,
                expectedVariant: expectedVariant,
              );
            }
            expect(tester.takeException(), isNull);
          }

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();

          expect(find.byKey(RamadanRouteSurface.baseColorKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.patternKey), findsNothing);
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'push/pop GoRouter (MaterialPage & CustomTransitionPage) menjaga permukaan rute kedua buram penuh tanpa ghosting rute pertama selama dan sesudah transisi pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          final captureKey = GlobalKey();
          const routeOneProbe = Color(0xFFFF00FF);
          final basePaper = brightness == Brightness.dark
              ? QurafyColors.dark.paper
              : QurafyColors.light.paper;
          final cardSurface = brightness == Brightness.dark
              ? QurafyColors.dark.surface
              : Colors.white;

          Future<({int diffPixels, int maxDelta, int probePixels})>
          inspectRegion({
            required Rect region,
            required Color expectedColor,
          }) async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(captureKey),
            );
            final ({Uint8List rgba, int width}) frame = (await tester.runAsync(
              () async {
                final image = await boundary.toImage(pixelRatio: 1.0);
                try {
                  final byteData = await image.toByteData(
                    format: ui.ImageByteFormat.rawRgba,
                  );
                  return (
                    rgba: byteData!.buffer.asUint8List(),
                    width: image.width,
                  );
                } finally {
                  image.dispose();
                }
              },
            ))!;

            final expectedR = (expectedColor.r * 255.0).round();
            final expectedG = (expectedColor.g * 255.0).round();
            final expectedB = (expectedColor.b * 255.0).round();

            var diffPixels = 0;
            var maxDelta = 0;
            var probePixels = 0;
            for (var y = region.top.floor(); y < region.bottom.floor(); y++) {
              for (var x = region.left.floor(); x < region.right.floor(); x++) {
                final idx = (y * frame.width + x) * 4;
                final r = frame.rgba[idx];
                final g = frame.rgba[idx + 1];
                final b = frame.rgba[idx + 2];
                if (r > 210 && g < 45 && b > 210) {
                  probePixels++;
                }
                final dr = (r - expectedR).abs();
                final dg = (g - expectedG).abs();
                final db = (b - expectedB).abs();
                final delta = dr > dg
                    ? (dr > db ? dr : db)
                    : (dg > db ? dg : db);
                if (delta > 0) {
                  diffPixels++;
                  if (delta > maxDelta) {
                    maxDelta = delta;
                  }
                }
              }
            }
            return (
              diffPixels: diffPixels,
              maxDelta: maxDelta,
              probePixels: probePixels,
            );
          }

          var dialogConfirmed = 0;
          var sheetConfirmed = 0;

          final router = GoRouter(
            initialLocation: AppRouter.dashboardPath,
            routes: [
              GoRoute(
                path: AppRouter.dashboardPath,
                builder: (context, state) => Scaffold(
                  appBar: AppBar(title: const Text('Beranda')),
                  body: Stack(
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(color: routeOneProbe),
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              key: const ValueKey('push_planner_route'),
                              onPressed: () =>
                                  context.push(AppRouter.createPlanPath),
                              child: const Text('Buat Rencana'),
                            ),
                            ElevatedButton(
                              key: const ValueKey('push_promo_route'),
                              onPressed: () =>
                                  context.push(AppRouter.proPromotionPath),
                              child: const Text('Promo'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GoRoute(
                path: AppRouter.createPlanPath,
                builder: (context, state) => Scaffold(
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  appBar: AppBar(title: const Text('Buat Rencana')),
                  body: Stack(
                    children: [
                      Positioned(
                        left: 24.0,
                        top: 60.0,
                        width: 272.0,
                        height: 160.0,
                        child: QfSurfaceCard(
                          color: cardSurface,
                          shadow: const [],
                          border: Border.all(
                            color: Colors.transparent,
                            width: 0.0,
                          ),
                          radius: 0.0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                key: const ValueKey('route2_dialog_btn'),
                                onPressed: () => showDialog<void>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Info'),
                                    actions: [
                                      TextButton(
                                        key: const ValueKey('route2_dialog_ok'),
                                        onPressed: () {
                                          dialogConfirmed++;
                                          Navigator.of(dialogContext).pop();
                                        },
                                        child: const Text('Tutup'),
                                      ),
                                    ],
                                  ),
                                ),
                                child: const Text('Dialog'),
                              ),
                              TextButton(
                                key: const ValueKey('route2_sheet_btn'),
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  builder: (sheetContext) => SafeArea(
                                    child: TextButton(
                                      key: const ValueKey('route2_sheet_ok'),
                                      onPressed: () {
                                        sheetConfirmed++;
                                        Navigator.of(sheetContext).pop();
                                      },
                                      child: const Text('Selesai'),
                                    ),
                                  ),
                                ),
                                child: const Text('Sheet'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GoRoute(
                path: AppRouter.proPromotionPath,
                pageBuilder: (context, state) =>
                    AppRouter.buildProPromotionPage(
                      pageKey: state.pageKey,
                      routeName: AppRouter.proPromotionPath,
                      child: Scaffold(
                        appBar: AppBar(title: const Text('Qurafy Pro')),
                        body: const Center(child: Text('PROMO_BODY')),
                      ),
                    ),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            RepaintBoundary(
              key: captureKey,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                locale: const Locale('id'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: QurafyTheme.light.copyWith(platform: TargetPlatform.iOS),
                darkTheme: QurafyTheme.dark.copyWith(
                  platform: TargetPlatform.iOS,
                ),
                themeMode: brightness == Brightness.dark
                    ? ThemeMode.dark
                    : ThemeMode.light,
                routerConfig: router,
                builder: (context, child) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: RamadanPreviewMode.instance,
                    builder: (context, isRamadanPreview, _) {
                      final inner = child ?? const SizedBox.shrink();
                      if (!isRamadanPreview) return inner;
                      return Theme(
                        data: RamadanTheme.themeFor(Theme.of(context)),
                        child: inner,
                      );
                    },
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(RamadanTopOrnamentVariant.home),
            ),
            findsNothing,
          );

          await tester.tap(find.byKey(const ValueKey('push_planner_route')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 180));

          final midTransitionRightStrip = await inspectRegion(
            region: const Rect.fromLTWH(220.0, 420.0, 80.0, 200.0),
            expectedColor: basePaper,
          );
          expect(midTransitionRightStrip.probePixels, 0);
          expect(tester.takeException(), isNull);

          await tester.pumpAndSettle();

          _expectOpaqueBaseSurface(tester, brightness: brightness);
          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.planner,
          );
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(RamadanTopOrnamentVariant.home),
            ),
            findsNothing,
          );

          final settledBackground = await inspectRegion(
            region: const Rect.fromLTWH(20.0, 420.0, 280.0, 300.0),
            expectedColor: basePaper,
          );
          final settledCardCorner = await inspectRegion(
            region: const Rect.fromLTWH(32.0, 130.0, 40.0, 40.0),
            expectedColor: cardSurface,
          );
          expect(settledBackground.probePixels, 0);
          expect(settledBackground.diffPixels, greaterThan(300));
          expect(settledCardCorner.probePixels, 0);
          expect(settledCardCorner.diffPixels, 0);

          await tester.tap(find.byKey(const ValueKey('route2_dialog_btn')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('route2_dialog_ok')));
          await tester.pumpAndSettle();
          expect(dialogConfirmed, 1);

          await tester.tap(find.byKey(const ValueKey('route2_sheet_btn')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('route2_sheet_ok')));
          await tester.pumpAndSettle();
          expect(sheetConfirmed, 1);

          router.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();

          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(
                RamadanTopOrnamentVariant.planner,
              ),
            ),
            findsNothing,
          );

          await tester.tap(find.byKey(const ValueKey('push_promo_route')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 160));
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();

          _expectOpaqueBaseSurface(tester, brightness: brightness);
          _expectTopOrnamentInBounds(
            tester,
            viewportWidth: 320.0,
            expectedVariant: RamadanTopOrnamentVariant.generic,
          );
          final promoBackground = await inspectRegion(
            region: const Rect.fromLTWH(20.0, 460.0, 280.0, 240.0),
            expectedColor: basePaper,
          );
          expect(promoBackground.probePixels, 0);

          router.pop();
          await tester.pumpAndSettle();
          expect(find.byKey(RamadanRouteSurface.topOrnamentKey), findsNothing);
          expect(
            find.byKey(
              RamadanTopOrnament.keyForVariant(
                RamadanTopOrnamentVariant.generic,
              ),
            ),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
