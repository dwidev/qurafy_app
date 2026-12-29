import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/domain/usecases/get_milestones_use_case.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/pages/milestone_page.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_trophy_tile.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

class MockGetMilestonesUseCase extends Mock implements GetMilestonesUseCase {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// Membungkus [MilestonePage] dengan locale, tema, dan text scale tertentu.
Widget _buildMilestoneApp({
  required MilestoneCubit cubit,
  required MockAuthBloc authBloc,
  Locale locale = const Locale('id'),
  double textScale = 1.3,
}) {
  return BlocProvider<MilestoneCubit>.value(
    value: cubit,
    child: BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          );
        },
        home: const MilestonePage(),
      ),
    ),
  );
}

/// Menemukan [MilestoneTrophyTile] berdasarkan kode trofi.
Finder _tileByCode(String code) {
  return find.byWidgetPredicate(
    (widget) => widget is MilestoneTrophyTile && widget.trophy.code == code,
  );
}

void main() {
  late MockGetMilestonesUseCase useCase;
  late MilestoneCubit cubit;
  late MockAuthBloc authBloc;

  setUp(() {
    useCase = MockGetMilestonesUseCase();
    cubit = MilestoneCubit(useCase);
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const Authenticated(
        user: User(
          id: 'user-1',
          firebaseUid: 'firebase-1',
          name: 'Ahmad',
          email: 'test@qurafy.com',
        ),
      ),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  testWidgets(
    'Koleksi Langka tampil sebagai grid 3 kolom tanpa overflow pada 320dp dengan textScale 1.3',
    (tester) async {
      tester.view.physicalSize = const Size(320.0, 800.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const progress = MilestoneProgress(
        juzCompleted: 5,
        schedulesCompleted: 12,
        khatamCount: 1,
        longestStreakDays: 14,
      );
      when(() => useCase(const NoParams()))
          .thenAnswer((_) async => const Right(progress));

      await tester.pumpWidget(
        _buildMilestoneApp(cubit: cubit, authBloc: authBloc),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Anggota Pro'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Koleksi Langka'), findsOneWidget);

      const expectedTitles = [
        'Perintis Qurafy',
        'Khatam Ramadan 1448 H',
        'Penjaga Fajar',
        'Penjaga Malam',
        'Ramadan 1448 H',
        'Pendukung Qurafy',
        'Anggota Pro',
      ];
      const expectedCaptions = [
        'Akun tahun rilis Qurafy',
        'Khatam di Ramadan',
        'Tilawah saat Subuh',
        'Sepertiga malam',
        'Aktif di Ramadan',
        'Dukung Qurafy',
        'Langganan Pro perdana',
      ];

      for (final title in expectedTitles) {
        expect(find.text(title), findsOneWidget);
      }
      for (final caption in expectedCaptions) {
        expect(find.text(caption), findsOneWidget);
      }

      final specialRects = [
        for (final trophy in kSpecialTrophies)
          tester.getRect(_tileByCode(trophy.code!)),
      ];

      expect(specialRects, hasLength(7));

      expect(specialRects[0].top, closeTo(specialRects[1].top, 0.5));
      expect(specialRects[1].top, closeTo(specialRects[2].top, 0.5));
      expect(specialRects[0].left, lessThan(specialRects[1].left));
      expect(specialRects[1].left, lessThan(specialRects[2].left));

      expect(specialRects[3].top, greaterThan(specialRects[0].bottom));
      expect(specialRects[3].top, closeTo(specialRects[4].top, 0.5));
      expect(specialRects[4].top, closeTo(specialRects[5].top, 0.5));
      expect(specialRects[3].left, closeTo(specialRects[0].left, 0.5));
      expect(specialRects[4].left, closeTo(specialRects[1].left, 0.5));
      expect(specialRects[5].left, closeTo(specialRects[2].left, 0.5));

      expect(specialRects[6].top, greaterThan(specialRects[3].bottom));
      expect(specialRects[6].left, closeTo(specialRects[0].left, 0.5));

      final khatamRect = tester.getRect(_tileByCode('khatam_1'));
      expect(specialRects[0].width, closeTo(khatamRect.width, 0.5));

      for (final trophy in kSpecialTrophies) {
        final badge = tester.widget<TrophyBadge>(
          find.descendant(
            of: _tileByCode(trophy.code!),
            matching: find.byType(TrophyBadge),
          ),
        );
        expect(badge.size, 64.0);
      }
    },
  );

  testWidgets(
    'Koleksi Langka tetap rapi 3 kolom tanpa overflow pada locale Inggris dan sebagian sudah terbuka',
    (tester) async {
      tester.view.physicalSize = const Size(320.0, 800.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const progress = MilestoneProgress(
        specialUnlocked: [
          SpecialMilestone(code: 'pioneer_qurafy'),
          SpecialMilestone(code: 'ramadan_khatam_2027'),
        ],
      );
      when(() => useCase(const NoParams()))
          .thenAnswer((_) async => const Right(progress));

      await tester.pumpWidget(
        _buildMilestoneApp(
          cubit: cubit,
          authBloc: authBloc,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Pro Member'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Rare collection'), findsOneWidget);
      expect(find.text('The last third of the night'), findsOneWidget);
      expect(find.text('Active in Ramadan'), findsOneWidget);
      expect(find.text('First Pro subscription'), findsOneWidget);

      final row1 = [
        tester.getRect(_tileByCode('pioneer_qurafy')),
        tester.getRect(_tileByCode('ramadan_khatam_2027')),
        tester.getRect(_tileByCode('dawn_guard')),
      ];
      expect(row1[0].top, closeTo(row1[1].top, 0.5));
      expect(row1[1].top, closeTo(row1[2].top, 0.5));
      expect(row1[0].left, lessThan(row1[1].left));
      expect(row1[1].left, lessThan(row1[2].left));
    },
  );

  testWidgets(
    'TrophyRevealDialog dan share card tidak overflow pada 320dp dengan textScale 1.3',
    (tester) async {
      tester.view.physicalSize = const Size(320.0, 800.0);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const progress = MilestoneProgress(
        juzCompleted: 30,
        schedulesCompleted: 1000,
        khatamCount: 10,
        longestStreakDays: 100,
        specialUnlocked: [
          SpecialMilestone(code: 'ramadan_khatam_2027'),
          SpecialMilestone(code: 'first_pro_member'),
        ],
      );
      when(() => useCase(const NoParams()))
          .thenAnswer((_) async => const Right(progress));

      await tester.pumpWidget(
        _buildMilestoneApp(cubit: cubit, authBloc: authBloc),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        _tileByCode('ramadan_khatam_2027'),
        300.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(_tileByCode('ramadan_khatam_2027'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));

      expect(find.text('Khatam Ramadan 1448 H'), findsWidgets);
      final shareButton = find.widgetWithText(InkWell, 'Bagikan');
      expect(shareButton, findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(shareButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Simpan'), findsOneWidget);
      expect(find.text('Salin Teks'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
