import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/haid/domain/entities/haid_pause.dart';
import 'package:qurafy_app/features/haid/presentation/bloc/haid_cubit.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/haid_pause_page.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_overview.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_plan.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_plan/khatam_plan_state.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import 'fake_haid_repository.dart';
import 'haid_tracker_page_test.dart' show createHaidCubit;

class _MockKhatamPlanBloc extends Mock implements KhatamPlanBloc {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
  });

  late FakeHaidRepository repository;
  late HaidCubit cubit;
  late _MockKhatamPlanBloc planBloc;

  setUp(() async {
    repository = FakeHaidRepository();
    final now = DateTime.now();
    repository.seedActive(now.subtract(const Duration(days: 2)));
    cubit = createHaidCubit(repository)
      ..applySettings(
        enabled: true,
        quranNoticeEnabled: true,
        periodLengthDays: 5,
      );
    await cubit.load();

    planBloc = _MockKhatamPlanBloc();
    when(() => planBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => planBloc.state).thenReturn(
      KhatamPlanLoaded(
        plan: KhatamPlan(
          id: 'p-1',
          name: 'Rencana Uji',
          startDate: DateTime(2026, 12, 1),
          targetDate: DateTime(2027, 1, 1),
          status: 'active',
        ),
        overview: KhatamOverview(
          totalDays: 30,
          completedDays: 6,
          missedDays: 0,
          remainingDays: 24,
          currentDay: 7,
          totalPages: 604,
          readPages: 120,
          progressPercentage: 20,
          status: 'active',
          streakDays: 4,
        ),
      ),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  Widget wrap() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<HaidCubit>.value(value: cubit),
        BlocProvider<KhatamPlanBloc>.value(value: planBloc),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: const HaidPausePage(),
      ),
    );
  }

  testWidgets('menampilkan status haid, perkiraan H, dan info rencana', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Khatam plan dijeda'), findsWidgets);
    expect(find.text('Haid dijeda'), findsNothing);
    expect(find.text('Hari ke-3'), findsOneWidget);
    expect(find.text('Mulai haid'), findsOneWidget);
    expect(find.text('Perkiraan selesai'), findsOneWidget);
    expect(find.text('Selesai haid'), findsOneWidget);
    expect(find.text('Tracker haid'), findsOneWidget);
    expect(find.text('Rencana Uji'), findsOneWidget);
    expect(find.textContaining('Hari 7 dari 30 hari'), findsOneWidget);
    expect(find.text('Target selesai'), findsOneWidget);
  });

  testWidgets('Selesai haid wajib memilih penyesuaian lalu mengirim pilihan', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Selesai haid'));
    await tester.pumpAndSettle();
    expect(find.text('Atur target khatam'), findsOneWidget);
    expect(find.text('Tetap target awal'), findsOneWidget);
    expect(find.text('Mundurkan target'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('haid_finish_option_shift')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('haid_finish_confirm_button')),
    );
    await tester.tap(find.byKey(const ValueKey('haid_finish_confirm_button')));
    await tester.pumpAndSettle();

    expect(repository.lastPlanAdjustment, HaidPlanAdjustment.shift);
    expect(cubit.state.isActive, isFalse);
  });

  testWidgets('batal di popup tidak memanggil API selesai haid', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    repository.events.clear();

    await tester.tap(find.text('Selesai haid'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('haid_finish_cancel_button')),
    );
    await tester.tap(find.byKey(const ValueKey('haid_finish_cancel_button')));
    await tester.pumpAndSettle();

    expect(repository.events, isEmpty);
    expect(cubit.state.isActive, isTrue);
  });
}
