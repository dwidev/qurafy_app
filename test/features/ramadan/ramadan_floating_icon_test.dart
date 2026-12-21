import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/design_system/ramadan_theme.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/router/app_navigator.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_event.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/features/ramadan/presentation/state/ramadan_preview_mode.dart';
import 'package:qurafy_app/features/ramadan/presentation/widgets/ramadan_floating_icon.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class _MockKhatamPlanBloc extends MockBloc<KhatamPlanEvent, KhatamPlanState>
    implements KhatamPlanBloc {}

/// Mengonfigurasi ukuran viewport uji (bawaan 320x800, rasio piksel 1.0) dan
/// mendaftarkan pemulihan otomatis di akhir test.
void _configureViewport(
  WidgetTester tester, {
  Size size = const Size(320.0, 800.0),
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Membungkus [child] dengan tema Qurafy/Ramadan, lokalisasi, padding aman,
/// skala teks, serta opsi kurangi gerak untuk pengujian widget terisolasi.
Widget _buildHostApp({
  required Widget child,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
  EdgeInsets padding = const EdgeInsets.only(top: 24.0, bottom: 16.0),
  bool disableAnimations = false,
  bool accessibleNavigation = false,
}) {
  final baseTheme = brightness == Brightness.dark
      ? QurafyTheme.dark
      : QurafyTheme.light;
  final theme = RamadanTheme.themeFor(baseTheme);

  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: theme,
    builder: (context, inner) {
      final mq = MediaQuery.of(context);
      return MediaQuery(
        data: mq.copyWith(
          padding: padding,
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
          accessibleNavigation: accessibleNavigation,
        ),
        child: inner!,
      );
    },
    home: Scaffold(body: child),
  );
}

/// Membungkus host tombol mengambang dengan [GoRouter] nyata yang mendaftarkan
/// rute `/` dan [AppRouter.createPlanPath] (`/khatam/create`).
Widget _buildRouterApp({
  required GoRouter router,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('id'),
}) {
  final baseTheme = brightness == Brightness.dark
      ? QurafyTheme.dark
      : QurafyTheme.light;

  return MaterialApp.router(
    routerConfig: router,
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: RamadanTheme.themeFor(baseTheme),
  );
}

void main() {
  setUp(() {
    RamadanPreviewMode.instance.reset();
    RamadanFloatingIcon.reset();
  });

  tearDown(() {
    RamadanPreviewMode.instance.reset();
    RamadanFloatingIcon.reset();
  });

  group('RamadanPreviewMode season & home visibility helpers', () {
    test('isRamadanSeason benar tepat di dalam jendela Ramadan 1448 H', () {
      expect(
        RamadanPreviewMode.isRamadanSeason(DateTime(2027, 2, 7, 23, 59)),
        isFalse,
      );
      expect(
        RamadanPreviewMode.isRamadanSeason(DateTime(2027, 2, 8, 0, 0)),
        isTrue,
      );
      expect(
        RamadanPreviewMode.isRamadanSeason(DateTime(2027, 2, 20, 12, 30)),
        isTrue,
      );
      expect(
        RamadanPreviewMode.isRamadanSeason(DateTime(2027, 3, 10, 23, 59, 59)),
        isTrue,
      );
      expect(
        RamadanPreviewMode.isRamadanSeason(DateTime(2027, 3, 11, 0, 0)),
        isFalse,
      );
    });

    test('isHomeEntryVisibleAt menggabungkan preview mode atau musim', () {
      final outside = DateTime(2026, 12, 21);
      final inside = DateTime(2027, 2, 15);

      expect(
        RamadanPreviewMode.instance.isHomeEntryVisibleAt(outside),
        isFalse,
      );
      expect(RamadanPreviewMode.instance.isHomeEntryVisibleAt(inside), isTrue);

      RamadanPreviewMode.instance.setEnabled(true);
      expect(RamadanPreviewMode.instance.isHomeEntryVisibleAt(outside), isTrue);
      expect(RamadanPreviewMode.instance.isHomeEntryVisibleAt(inside), isTrue);
    });
  });

  group('RamadanFloatingIcon visibility', () {
    testWidgets(
      'tersembunyi saat preview false di luar musim dan tampil saat preview true',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          _buildHostApp(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SizedBox.expand(),
                RamadanFloatingIcon(nowProvider: () => DateTime(2026, 12, 21)),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanFloatingIcon.bubbleKey), findsNothing);

        RamadanPreviewMode.instance.setEnabled(true);
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanFloatingIcon.bubbleKey), findsOneWidget);

        RamadanPreviewMode.instance.setEnabled(false);
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanFloatingIcon.bubbleKey), findsNothing);
      },
    );

    testWidgets(
      'tampil saat tanggal berada di dalam musim Ramadan meski preview false',
      (tester) async {
        _configureViewport(tester);

        await tester.pumpWidget(
          _buildHostApp(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SizedBox.expand(),
                RamadanFloatingIcon(nowProvider: () => DateTime(2027, 2, 18)),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(RamadanFloatingIcon.bubbleKey), findsOneWidget);
      },
    );
  });

  group('RamadanFloatingIcon drag, safe bounds, dan session memory', () {
    testWidgets(
      'drag memindahkan posisi, selalu clamp ke batas aman, bertahan antar rebuild, dan bisa di-reset',
      (tester) async {
        _configureViewport(tester, size: const Size(360.0, 800.0));
        RamadanPreviewMode.instance.setEnabled(true);

        const topPadding = 24.0;
        const bottomPadding = 16.0;
        const minX = RamadanFloatingIcon.horizontalMargin;
        const maxX =
            360.0 -
            RamadanFloatingIcon.horizontalMargin -
            RamadanFloatingIcon.bubbleSize;
        const minY =
            topPadding + kToolbarHeight + RamadanFloatingIcon.topSafeGap;
        const maxY =
            800.0 -
            bottomPadding -
            RamadanFloatingIcon.bottomSafeGap -
            RamadanFloatingIcon.bubbleSize;

        await tester.pumpWidget(
          _buildHostApp(
            padding: const EdgeInsets.only(
              top: topPadding,
              bottom: bottomPadding,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SizedBox.expand(),
                RamadanFloatingIcon(
                  nowProvider: () => DateTime(2026, 12, 21),
                  onTap: () {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bubbleFinder = find.byKey(RamadanFloatingIcon.bubbleKey);
        final initialTopLeft = tester.getTopLeft(bubbleFinder);
        expect(initialTopLeft.dx, closeTo(maxX, 0.5));
        expect(initialTopLeft.dy, closeTo(maxY, 0.5));

        await tester.drag(bubbleFinder, const Offset(-1000.0, -1000.0));
        await tester.pumpAndSettle();

        final clampedTopLeft = tester.getTopLeft(bubbleFinder);
        expect(clampedTopLeft.dx, closeTo(minX, 0.5));
        expect(clampedTopLeft.dy, closeTo(minY, 0.5));
        expect(
          clampedTopLeft.dy,
          greaterThanOrEqualTo(topPadding + kToolbarHeight),
        );

        await tester.drag(bubbleFinder, const Offset(1000.0, 1000.0));
        await tester.pumpAndSettle();

        final clampedBottomRight = tester.getTopLeft(bubbleFinder);
        expect(clampedBottomRight.dx, closeTo(maxX, 0.5));
        expect(clampedBottomRight.dy, closeTo(maxY, 0.5));

        await tester.drag(bubbleFinder, const Offset(-120.0, -200.0));
        await tester.pumpAndSettle();

        final movedPos = tester.getTopLeft(bubbleFinder);
        expect(movedPos.dx, lessThan(maxX - 50.0));
        expect(movedPos.dy, lessThan(maxY - 100.0));
        expect(RamadanFloatingIcon.sessionPosition, isNotNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _buildHostApp(
            padding: const EdgeInsets.only(
              top: topPadding,
              bottom: bottomPadding,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SizedBox.expand(),
                RamadanFloatingIcon(
                  nowProvider: () => DateTime(2026, 12, 21),
                  onTap: () {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final restoredPos = tester.getTopLeft(bubbleFinder);
        expect(restoredPos.dx, closeTo(movedPos.dx, 0.5));
        expect(restoredPos.dy, closeTo(movedPos.dy, 0.5));

        RamadanFloatingIcon.reset();
        expect(RamadanFloatingIcon.sessionPosition, isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          _buildHostApp(
            padding: const EdgeInsets.only(
              top: topPadding,
              bottom: bottomPadding,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SizedBox.expand(),
                RamadanFloatingIcon(
                  nowProvider: () => DateTime(2026, 12, 21),
                  onTap: () {},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final resetPos = tester.getTopLeft(bubbleFinder);
        expect(resetPos.dx, closeTo(maxX, 0.5));
        expect(resetPos.dy, closeTo(maxY, 0.5));
      },
    );

    testWidgets('posisi tetap ter-clamp saat ukuran constraint menyusut', (
      tester,
    ) async {
      _configureViewport(tester, size: const Size(420.0, 820.0));
      RamadanPreviewMode.instance.setEnabled(true);

      await tester.pumpWidget(
        _buildHostApp(
          child: SizedBox(
            width: 420.0,
            height: 820.0,
            child: RamadanFloatingIcon(
              nowProvider: () => DateTime(2026, 12, 21),
              onTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bubbleFinder = find.byKey(RamadanFloatingIcon.bubbleKey);
      await tester.drag(bubbleFinder, const Offset(400.0, 400.0));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _buildHostApp(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 320.0,
              height: 520.0,
              child: RamadanFloatingIcon(
                nowProvider: () => DateTime(2026, 12, 21),
                onTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rect = tester.getRect(bubbleFinder);
      expect(
        rect.right,
        lessThanOrEqualTo(320.0 - RamadanFloatingIcon.horizontalMargin + 0.5),
      );
      expect(
        rect.bottom,
        lessThanOrEqualTo(
          520.0 - 16.0 - RamadanFloatingIcon.bottomSafeGap + 0.5,
        ),
      );
    });
  });

  group('RamadanFloatingIcon tap vs drag & navigasi', () {
    testWidgets(
      'tap murni membuka alur buat rencana Ramadan (/khatam/create?ramadan=1), sedangkan drag tidak memicu navigasi',
      (tester) async {
        _configureViewport(tester);
        RamadanPreviewMode.instance.setEnabled(true);

        final planBloc = _MockKhatamPlanBloc();
        whenListen(
          planBloc,
          const Stream<KhatamPlanState>.empty(),
          initialState: KhatamPlanEmpty(),
        );
        addTearDown(planBloc.close);

        var backgroundTaps = 0;
        String? navigatedLocation;
        KhatamPlanBloc? receivedBloc;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => BlocProvider<KhatamPlanBloc>.value(
                value: planBloc,
                child: Scaffold(
                  body: Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: ElevatedButton(
                          key: const ValueKey('home_bg_button'),
                          onPressed: () => backgroundTaps++,
                          child: const Text('Home'),
                        ),
                      ),
                      RamadanFloatingIcon(
                        nowProvider: () => DateTime(2026, 12, 21),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.createPlanPath,
              builder: (context, state) {
                navigatedLocation = state.uri.toString();
                receivedBloc = state.extra as KhatamPlanBloc?;
                return Scaffold(
                  body: Center(
                    child: Text(
                      'CREATE_PLAN_RAMADAN_${state.uri.queryParameters['ramadan']}',
                      key: const ValueKey('create_plan_ramadan_marker'),
                    ),
                  ),
                );
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        final bubbleFinder = find.byKey(RamadanFloatingIcon.bubbleKey);

        await tester.tap(find.byKey(const ValueKey('home_bg_button')));
        await tester.pumpAndSettle();
        expect(backgroundTaps, 1);

        await tester.drag(bubbleFinder, const Offset(-12.0, 0.0));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('create_plan_ramadan_marker')),
          findsNothing,
        );

        await tester.drag(bubbleFinder, const Offset(-90.0, -140.0));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('create_plan_ramadan_marker')),
          findsNothing,
        );

        await tester.tap(bubbleFinder);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('create_plan_ramadan_marker')),
          findsOneWidget,
        );
        expect(find.text('CREATE_PLAN_RAMADAN_1'), findsOneWidget);
        expect(navigatedLocation, '${AppRouter.createPlanPath}?ramadan=1');
        expect(receivedBloc, same(planBloc));
      },
    );

    testWidgets(
      'AppNavigator.openCreatePlan meneruskan query ramadan=1 dan initialName bila diisi',
      (tester) async {
        _configureViewport(tester);

        final planBloc = _MockKhatamPlanBloc();
        whenListen(
          planBloc,
          const Stream<KhatamPlanState>.empty(),
          initialState: KhatamPlanEmpty(),
        );
        addTearDown(planBloc.close);

        Uri? capturedUri;
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => BlocProvider<KhatamPlanBloc>.value(
                value: planBloc,
                child: Builder(
                  builder: (innerContext) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        key: const ValueKey('open_ramadan_create_btn'),
                        onPressed: () => AppNavigator.openCreatePlan(
                          context: innerContext,
                          ramadanFlow: true,
                          initialName: 'Khatam Ramadan',
                        ),
                        child: const Text('Buka'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: AppRouter.createPlanPath,
              builder: (context, state) {
                capturedUri = state.uri;
                return const Scaffold(body: Text('TARGET'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(_buildRouterApp(router: router));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('open_ramadan_create_btn')));
        await tester.pumpAndSettle();

        expect(capturedUri?.path, AppRouter.createPlanPath);
        expect(capturedUri?.queryParameters['ramadan'], '1');
        expect(capturedUri?.queryParameters['initialName'], 'Khatam Ramadan');
      },
    );

    testWidgets(
      'Semantics mengekspos label Mode Ramadan / Ramadan Mode, button, hit target 56dp, dan aksi tap',
      (tester) async {
        _configureViewport(tester);
        RamadanPreviewMode.instance.setEnabled(true);

        final semanticsHandle = tester.ensureSemantics();
        try {
          var tapped = 0;
          await tester.pumpWidget(
            _buildHostApp(
              locale: const Locale('id'),
              child: RamadanFloatingIcon(
                nowProvider: () => DateTime(2026, 12, 21),
                onTap: () => tapped++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final bubbleFinder = find.byKey(RamadanFloatingIcon.bubbleKey);
          final bubbleSize = tester.getSize(bubbleFinder);
          expect(bubbleSize.width, greaterThanOrEqualTo(48.0));
          expect(bubbleSize.height, greaterThanOrEqualTo(48.0));
          expect(bubbleSize.width, RamadanFloatingIcon.bubbleSize);
          expect(bubbleSize.height, RamadanFloatingIcon.bubbleSize);

          final idNode = tester.getSemantics(
            find.bySemanticsLabel('Mode Ramadan'),
          );
          expect(idNode.label, 'Mode Ramadan');
          expect(idNode.flagsCollection.isButton, isTrue);

          tester.semantics.tap(find.semantics.byLabel('Mode Ramadan'));
          await tester.pumpAndSettle();
          expect(tapped, 1);

          await tester.pumpWidget(
            _buildHostApp(
              locale: const Locale('en'),
              child: RamadanFloatingIcon(
                nowProvider: () => DateTime(2026, 12, 21),
                onTap: () => tapped++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final enNode = tester.getSemantics(
            find.bySemanticsLabel('Ramadan Mode'),
          );
          expect(enNode.label, 'Ramadan Mode');
          expect(enNode.flagsCollection.isButton, isTrue);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });

  group('RamadanFloatingIcon tema, 320dp, textScale 1.3, dan reduce motion', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      for (final reduceMotion in [false, true]) {
        testWidgets(
          'render aman pada ${brightness.name}, 320dp, textScale 1.3, reduceMotion=$reduceMotion, dan pumpAndSettle selesai',
          (tester) async {
            _configureViewport(tester, size: const Size(320.0, 640.0));
            RamadanPreviewMode.instance.setEnabled(true);

            await tester.pumpWidget(
              _buildHostApp(
                brightness: brightness,
                textScale: 1.3,
                disableAnimations: reduceMotion,
                accessibleNavigation: reduceMotion,
                child: RamadanFloatingIcon(
                  nowProvider: () => DateTime(2026, 12, 21),
                  onTap: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();

            await tester.pump(const Duration(milliseconds: 900));
            await tester.pumpAndSettle();

            expect(find.byKey(RamadanFloatingIcon.bubbleKey), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
