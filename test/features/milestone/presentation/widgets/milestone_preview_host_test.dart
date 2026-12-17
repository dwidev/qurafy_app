import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/usecases/get_milestones_use_case.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/milestone_preview_host.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../subscription/helpers/entitlement_test_helpers.dart';

class MockGetMilestonesUseCase extends Mock implements GetMilestonesUseCase {}

void main() {
  late MockGetMilestonesUseCase useCase;
  late EntitlementCubit entitlementCubit;
  late MilestoneCubit milestoneCubit;

  setUp(() {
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
}
