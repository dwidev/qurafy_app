import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/usecases/get_milestones_use_case.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_preview_host.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../subscription/helpers/entitlement_test_helpers.dart';

class MockGetMilestonesUseCase extends Mock implements GetMilestonesUseCase {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockGetMilestonesUseCase useCase;
  late EntitlementCubit entitlementCubit;
  late MilestoneCubit milestoneCubit;
  late MockAuthBloc authBloc;

  const authenticatedUser = User(
    id: 'user-1',
    firebaseUid: 'firebase-1',
    name: 'Ahmad',
    email: 'test@qurafy.com',
  );

  void stubAuthenticated() {
    when(() => authBloc.state)
        .thenReturn(const Authenticated(user: authenticatedUser));
  }

  void stubUnauthenticated() {
    when(() => authBloc.state).thenReturn(const Unauthenticated());
  }

  setUp(() {
    authBloc = MockAuthBloc();
    stubAuthenticated();
    useCase = MockGetMilestonesUseCase();
    when(() => useCase(const NoParams()))
        .thenAnswer((_) async => const Right(MilestoneProgress()));

    milestoneCubit = MilestoneCubit(useCase);
    getIt.registerFactory<MilestoneCubit>(() => milestoneCubit);
    entitlementCubit = buildEntitlementCubit(FakeEntitlementRepository());
  });

  tearDown(() async {
    await milestoneCubit.close();
    await entitlementCubit.close();
    if (getIt.isRegistered<MilestoneCubit>()) {
      getIt.unregister<MilestoneCubit>();
    }
  });

  testWidgets('lencana baru dari EntitlementCubit muncul tanpa fetch ulang', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<MilestoneCubit>.value(value: milestoneCubit),
          BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
          BlocProvider<AuthBloc>.value(value: authBloc),
        ],
        child: MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: QurafyTheme.light,
          home: const Scaffold(body: MilestonePreviewHost()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anggota Pro'), findsNothing);
    verify(() => useCase(const NoParams())).called(1);

    clearInteractions(useCase);
    entitlementCubit.publishNewlyUnlocked(['first_pro_member']);
    await tester.pumpAndSettle();

    expect(find.text('Anggota Pro'), findsOneWidget);
    verifyNever(() => useCase(const NoParams()));
  });

  const userA = MilestoneProgress(
    juzCompleted: 1,
    schedulesCompleted: 1,
    longestStreakDays: 10,
    specialUnlocked: [SpecialMilestone(code: 'first_pro_member')],
  );

  Widget hostApp({required bool showHost}) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MilestoneCubit>.value(value: milestoneCubit),
        BlocProvider<EntitlementCubit>.value(value: entitlementCubit),
        BlocProvider<AuthBloc>.value(value: authBloc),
      ],
      child: MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(
          body: showHost ? const MilestonePreviewHost() : const SizedBox(),
        ),
      ),
    );
  }

  testWidgets(
    'ganti akun A ke B langsung membuang angka A tanpa buka Lihat semua',
    (tester) async {
      final pendingB = Completer<Either<Failure, MilestoneProgress>>();
      var call = 0;
      when(() => useCase(const NoParams())).thenAnswer((_) {
        call++;
        return call == 1 ? Future.value(const Right(userA)) : pendingB.future;
      });
      await tester.pumpWidget(hostApp(showHost: true));
      await tester.pumpAndSettle();
      expect(find.text('Streak 10 hari'), findsOneWidget);
      expect(find.text('Anggota Pro'), findsOneWidget);

      // Reset saat logout/ganti akun: host masih terpasang.
      milestoneCubit.reset();
      await tester.pumpAndSettle();
      expect(find.text('Streak 10 hari'), findsNothing);
      expect(find.text('Anggota Pro'), findsNothing);
      expect(find.text('1 jadwal'), findsNothing);

      pendingB.complete(const Right(MilestoneProgress(schedulesCompleted: 0)));
      await tester.pumpAndSettle();
      expect(find.text('Anggota Pro'), findsNothing);
      expect(find.text('Pencapaian'), findsOneWidget);
      verify(() => useCase(const NoParams())).called(2);
    },
  );

  testWidgets(
    'reset saat host tidak terpasang lalu dipasang lagi memuat data akun baru',
    (tester) async {
      final pendingB = Completer<Either<Failure, MilestoneProgress>>();
      var call = 0;
      when(() => useCase(const NoParams())).thenAnswer((_) {
        call++;
        return call == 1 ? Future.value(const Right(userA)) : pendingB.future;
      });
      await tester.pumpWidget(hostApp(showHost: true));
      await tester.pumpAndSettle();
      expect(find.text('Streak 10 hari'), findsOneWidget);

      await tester.pumpWidget(hostApp(showHost: false));
      milestoneCubit.reset();

      await tester.pumpWidget(hostApp(showHost: true));
      await tester.pumpAndSettle();
      expect(find.text('Streak 10 hari'), findsNothing);

      pendingB.complete(const Right(MilestoneProgress()));
      await tester.pumpAndSettle();
      expect(find.text('Anggota Pro'), findsNothing);
      verify(() => useCase(const NoParams())).called(2);
    },
  );

  testWidgets('Initial + Unauthenticated tidak memuat milestone', (
    tester,
  ) async {
    stubUnauthenticated();
    await tester.pumpWidget(hostApp(showHost: true));
    await tester.pumpAndSettle();

    verifyNever(() => useCase(const NoParams()));
    expect(find.text('Pencapaian'), findsNothing);
  });

  testWidgets('Initial + Authenticated memuat milestone', (tester) async {
    stubAuthenticated();
    await tester.pumpWidget(hostApp(showHost: true));
    await tester.pumpAndSettle();

    verify(() => useCase(const NoParams())).called(1);
    expect(find.text('Pencapaian'), findsOneWidget);
  });

  testWidgets('reset saat Unauthenticated tidak memuat ulang', (tester) async {
    await tester.pumpWidget(hostApp(showHost: true));
    await tester.pumpAndSettle();
    verify(() => useCase(const NoParams())).called(1);

    clearInteractions(useCase);
    stubUnauthenticated();
    milestoneCubit.reset();
    await tester.pumpAndSettle();

    verifyNever(() => useCase(const NoParams()));
  });
}
