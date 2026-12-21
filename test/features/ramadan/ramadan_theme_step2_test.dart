import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/ramadan_brand.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/core/widgets/avatar/qf_avatar.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/features/dashboard/home_screen.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/usecases/get_milestones_use_case.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/pages/milestone_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/pages/ramadan_settings_page.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class _MockGetMilestonesUseCase extends Mock implements GetMilestonesUseCase {}

/// Mengonfigurasi viewport sempit 320dp dengan kepadatan 1.0 dan memulihkannya
/// otomatis setelah pengujian selesai.
void _configureNarrowViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(320.0, 800.0);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Membungkus [home] dengan pola [MaterialApp.builder] yang identik dengan
/// `main.dart`: saat [RamadanPreviewMode] aktif, [RamadanTheme.themeFor]
/// dipasang tanpa overlay global apa pun; saat mati, tree tetap asli.
Widget _buildPreviewShellApp({
  required Widget home,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: QurafyTheme.light,
    darkTheme: QurafyTheme.dark,
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    builder: (context, child) {
      final mediaQuery = MediaQuery.of(context);
      final scaled = MediaQuery(
        data: mediaQuery.copyWith(textScaler: TextScaler.linear(textScale)),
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
    home: home,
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

  const _SimpleReaderPlannerPage({
    required this.scrollController,
    required this.onCompleteTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Al-Baqarah · Juz 1')),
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

  group('RamadanThemeMarker & polesan datar RamadanTheme.themeFor', () {
    test('tema standar tidak membawa RamadanThemeMarker', () {
      expect(RamadanThemeMarker.isActiveTheme(QurafyTheme.light), isFalse);
      expect(RamadanThemeMarker.isActiveTheme(QurafyTheme.dark), isFalse);
    });

    test('themeFor menyematkan RamadanThemeMarker, hairline AppBar, card datar, tombol AA, dan idempoten', () {
      for (final base in [QurafyTheme.light, QurafyTheme.dark]) {
        final themed = RamadanTheme.themeFor(base);
        final reThemed = RamadanTheme.themeFor(themed);
        final expectedColors = base.brightness == Brightness.dark
            ? QurafyColors.ramadanDark
            : QurafyColors.ramadanLight;

        expect(RamadanThemeMarker.isActiveTheme(themed), isTrue);
        expect(RamadanThemeMarker.isActiveTheme(reThemed), isTrue);
        expect(themed.appBarTheme.shape, isA<Border>());
        expect(
          (themed.appBarTheme.shape as Border).bottom.width,
          greaterThan(0.0),
        );
        expect(themed.appBarTheme.elevation, 0.0);
        expect(themed.appBarTheme.titleTextStyle?.fontSize, 18.0);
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

  group('HomeScreen shell, QfSectionLabel polos, dan navigasi Ramadan', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'tanpa overlay global, QfSectionLabel tetap polos, satu RamadanBrandMark mengikuti tab aktif, dan interaksi aman pada ${brightness.name} 320dp 1.3x',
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
          expect(find.byKey(RamadanBrandMark.markKey), findsNothing);
          expect(
            find.byKey(HomeScreen.ramadanNavActiveAccentKey),
            findsNothing,
          );
          expect(tester.takeException(), isNull);

          RamadanPreviewMode.instance.setEnabled(true);
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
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
              matching: find.byKey(RamadanBrandMark.markKey),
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
        'MilestonePage tetap tenang tanpa overlay maupun mark QfSectionLabel dan bebas overflow pada ${brightness.name}',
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
        },
      );
    }
  });

  group('Reader/Planner & Pengaturan dengan tema Ramadan pada 320dp + textScale 1.3', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'Reader/Planner tenang tanpa overlay atau mark section, tombol & scroll mulus pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);
          var completed = 0;

          await tester.pumpWidget(
            _buildPreviewShellApp(
              brightness: brightness,
              home: _SimpleReaderPlannerPage(
                scrollController: scrollController,
                onCompleteTap: () => completed++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          expect(find.byType(RamadanBrandMark), findsNothing);
          expect(
            find.descendant(
              of: find.byType(QfSectionLabel),
              matching: find.byType(RamadanBrandMark),
            ),
            findsNothing,
          );

          await tester.tap(
            find.byKey(const ValueKey('reader_complete_button')),
          );
          await tester.pumpAndSettle();
          expect(completed, 1);

          await tester.drag(find.byType(ListView), const Offset(0.0, -300.0));
          await tester.pumpAndSettle();
          expect(scrollController.offset, greaterThan(0.0));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'RamadanSettingsPage merender tenang tanpa overflow dan QfSectionLabel polos pada ${brightness.name}',
        (tester) async {
          _configureNarrowViewport(tester);
          RamadanPreviewMode.instance.setEnabled(true);

          await tester.pumpWidget(
            _buildPreviewShellApp(
              brightness: brightness,
              home: const RamadanSettingsPage(),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('ramadan_ambient_overlay')),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byType(QfSectionLabel),
              matching: find.byType(RamadanBrandMark),
            ),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
