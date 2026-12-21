import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_ornaments.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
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
/// `main.dart`: latar dasar halaman selalu dipasang, dan saat
/// [RamadanPreviewMode] aktif, [RamadanTheme.themeFor] serta
/// [RamadanAppBackground] dipasang (pola di belakang konten, ornamen atas di
/// foreground); saat mati, tidak ada pola latar maupun ornamen atas global.
Widget _buildPreviewShellApp({
  required Widget home,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
  EdgeInsets? viewPadding,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    darkTheme: QurafyTheme.dark,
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
            final baseTheme = Theme.of(context);
            final baseColor = baseTheme.brightness == Brightness.dark
                ? QurafyColors.dark.paper
                : QurafyColors.light.paper;
            if (!isRamadanPreview) {
              return ColoredBox(color: baseColor, child: scaled);
            }
            return Theme(
              data: RamadanTheme.themeFor(baseTheme),
              child: RamadanAppBackground(baseColor: baseColor, child: scaled),
            );
          },
        ),
      );
    },
    home: home,
  );
}

/// Memeriksa batas posisi ornamen atas foreground berada sepenuhnya di dalam
/// viewport [viewportWidth] di pojok kanan atas dekat [topPadding].
void _expectTopOrnamentInBounds(
  WidgetTester tester, {
  double viewportWidth = 320.0,
  double topPadding = 0.0,
}) {
  final ornamentFinder = find.byKey(RamadanPagePatternLayer.topOrnamentKey);
  expect(ornamentFinder, findsOneWidget);
  final rect = tester.getRect(ornamentFinder);
  expect(rect.width, RamadanTheme.topOrnamentWidth);
  expect(rect.height, RamadanTheme.topOrnamentHeight);
  expect(rect.top, greaterThanOrEqualTo(topPadding));
  expect(rect.bottom, lessThan(topPadding + 100.0));
  expect(rect.right, lessThanOrEqualTo(viewportWidth));
  expect(rect.left, greaterThanOrEqualTo(viewportWidth - 80.0));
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

  const _SimpleReaderPlannerPage({
    required this.scrollController,
    required this.onCompleteTap,
    required this.onHeaderActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(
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
        expect(
          themed.appBarTheme.actionsPadding,
          const EdgeInsets.only(
            right: RamadanTheme.topOrnamentActionsRightPadding,
          ),
        );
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

  group('Bukti piksel RamadanAppBackground di belakang kartu buram & ornamen atas', () {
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
            320.0 -
                RamadanTheme.topOrnamentRightInset -
                RamadanTheme.topOrnamentWidth,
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
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsNothing,
          );

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          expect(
            find.byKey(RamadanPagePatternLayer.patternKey),
            findsOneWidget,
          );
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsOneWidget,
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
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsNothing,
          );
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
          );
          final ornamentRect = tester.getRect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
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
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
          expect(
            find.byKey(const ValueKey('ramadan_page_corner_ornament')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          final scaffoldCtx = tester.element(find.byType(Scaffold));
          expect(
            Theme.of(scaffoldCtx).scaffoldBackgroundColor,
            Colors.transparent,
          );
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsOneWidget);
          _expectTopOrnamentInBounds(tester, viewportWidth: 320.0);
          final bellRect = tester.getRect(find.byIcon(LucideIcons.bell));
          final topOrnamentRect = tester.getRect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
          );
          expect(bellRect.right, lessThanOrEqualTo(topOrnamentRect.left));
          expect(
            find.byKey(RamadanPagePatternLayer.patternKey),
            findsOneWidget,
          );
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
          expect(
            find.byKey(RamadanPagePatternLayer.patternKey),
            findsOneWidget,
          );

          RamadanPreviewMode.instance.setEnabled(false);
          await tester.pumpAndSettle();
          expect(find.byKey(RamadanLanternCluster.clusterKey), findsNothing);
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsNothing,
          );
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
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
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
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
          final patternFinder = find.byKey(RamadanPagePatternLayer.patternKey);
          expect(patternFinder, findsOneWidget);
          final topOrnamentFinder = find.byKey(
            RamadanPagePatternLayer.topOrnamentKey,
          );
          expect(topOrnamentFinder, findsOneWidget);
          final topOrnamentRect = tester.getRect(topOrnamentFinder);
          expect(topOrnamentRect.right, lessThanOrEqualTo(320.0));
          expect(topOrnamentRect.top, greaterThanOrEqualTo(0.0));
          expect(
            find.ancestor(
              of: topOrnamentFinder,
              matching: find.byType(IgnorePointer),
            ),
            findsWidgets,
          );
          expect(
            find.ancestor(
              of: topOrnamentFinder,
              matching: find.byType(ExcludeSemantics),
            ),
            findsWidgets,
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

          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsNothing,
          );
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
          expect(
            find.byKey(RamadanPagePatternLayer.patternKey),
            findsOneWidget,
          );
          _expectTopOrnamentInBounds(tester, viewportWidth: 320.0);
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
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsNothing,
          );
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
          RamadanPreviewMode.instance.setEnabled(true);

          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);
          var completed = 0;
          var headerActionTaps = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              brightness: brightness,
              home: _SimpleReaderPlannerPage(
                scrollController: scrollController,
                onCompleteTap: () => completed++,
                onHeaderActionTap: () => headerActionTaps++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          expect(
            find.byKey(RamadanPagePatternLayer.patternKey),
            findsOneWidget,
          );
          _expectTopOrnamentInBounds(tester, viewportWidth: 320.0);
          final readerActionRect = tester.getRect(
            find.byKey(const ValueKey('reader_header_action')),
          );
          final topOrnamentRect = tester.getRect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
          );
          expect(
            readerActionRect.right,
            lessThanOrEqualTo(topOrnamentRect.left),
          );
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
          expect(find.byKey(RamadanPagePatternLayer.patternKey), findsNothing);
          expect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'QuranReaderHeaderDelegate menggeser ikon tajwid & preferensi menjauhi ornamen atas, keduanya bisa di-tap, dan bebas overflow pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          var tajweedTaps = 0;
          var prefsTaps = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              brightness: brightness,
              home: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: QuranReaderHeaderDelegate(
                        surahName: 'Al-Baqarah',
                        statusBarHeight: 0.0,
                        onBackPressed: () {},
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

          _expectTopOrnamentInBounds(tester, viewportWidth: 320.0);
          final ornamentRect = tester.getRect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
          );
          final prefsButton = find.byIcon(LucideIcons.slidersHorizontal);
          final tajweedButton = find.byIcon(LucideIcons.info);
          expect(
            tester.getRect(prefsButton).right,
            lessThanOrEqualTo(ornamentRect.left),
          );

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
        'AppBar gaya Khatam Planner dengan judul 2 baris dan 3 ikon aksi + actionsPadding Ramadan bebas overflow & dapat di-tap pada ${brightness.name} 320dp 1.3x',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          var calendarTaps = 0;
          var archiveTaps = 0;
          var menuSelected = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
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

          _expectTopOrnamentInBounds(tester, viewportWidth: 320.0);
          final ornamentRect = tester.getRect(
            find.byKey(RamadanPagePatternLayer.topOrnamentKey),
          );
          final moreButton = find.byKey(const ValueKey('planner_more_action'));
          expect(
            tester.getRect(moreButton).right,
            lessThanOrEqualTo(ornamentRect.left),
          );
          expect(tester.takeException(), isNull);

          await tester.tap(
            find.byKey(const ValueKey('planner_calendar_action')),
          );
          await tester.pumpAndSettle();
          expect(calendarTaps, 1);

          await tester.tap(
            find.byKey(const ValueKey('planner_archive_action')),
          );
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
}
