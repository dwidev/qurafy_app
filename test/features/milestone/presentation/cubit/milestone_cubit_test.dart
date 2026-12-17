import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_overlay.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/usecases/get_milestones_use_case.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_cubit.dart';
import 'package:qurafy_app/features/milestone/presentation/cubit/milestone_state.dart';

class MockGetMilestonesUseCase extends Mock implements GetMilestonesUseCase {}

void main() {
  late MockGetMilestonesUseCase useCase;
  late MilestoneCubit cubit;

  setUp(() {
    useCase = MockGetMilestonesUseCase();
    cubit = MilestoneCubit(useCase);
  });

  tearDown(() => cubit.close());

  MilestoneProgress progressWith({List<String> codes = const []}) =>
      MilestoneProgress(
        juzCompleted: 3,
        specialUnlocked: [
          for (final code in codes) SpecialMilestone(code: code),
        ],
      );

  test(
    'kode baru disisipkan ke state Loaded tanpa memanggil use case lagi',
    () async {
      when(() => useCase(const NoParams()))
          .thenAnswer((_) async => Right(progressWith()));

      await cubit.load();
      expect(
        (cubit.state as MilestoneLoaded).progress.unlockedSpecialCodes,
        isEmpty,
      );

      cubit.mergeUnlockedCodes(['first_pro_member']);

      final loaded = cubit.state as MilestoneLoaded;
      expect(
        loaded.progress.unlockedSpecialCodes,
        contains('first_pro_member'),
      );
      verify(() => useCase(const NoParams())).called(1);
    },
  );

  test('kode duplikat tidak menambah entri ganda', () async {
    when(() => useCase(const NoParams()))
        .thenAnswer((_) async => Right(progressWith()));

    await cubit.load();
    cubit.mergeUnlockedCodes(['first_pro_member']);
    cubit.mergeUnlockedCodes(['first_pro_member']);

    expect(
      (cubit.state as MilestoneLoaded).progress.specialUnlocked,
      hasLength(1),
    );
  });

  test('kode yang sudah ada dari server tidak diduplikasi', () async {
    when(
      () => useCase(const NoParams()),
    ).thenAnswer((_) async => Right(progressWith(codes: ['first_pro_member'])));

    await cubit.load();
    cubit.mergeUnlockedCodes(['first_pro_member']);

    expect(
      (cubit.state as MilestoneLoaded).progress.specialUnlocked,
      hasLength(1),
    );
  });

  test('kode saat Loading ditahan lalu muncul setelah Loaded', () async {
    final pending = Completer<Either<Failure, MilestoneProgress>>();
    when(() => useCase(const NoParams())).thenAnswer((_) => pending.future);

    final loading = cubit.load();
    expect(cubit.state, isA<MilestoneLoading>());

    cubit.mergeUnlockedCodes(['first_pro_member']);
    expect(cubit.state, isA<MilestoneLoading>());

    pending.complete(Right(progressWith()));
    await loading;

    expect(
      (cubit.state as MilestoneLoaded).progress.unlockedSpecialCodes,
      contains('first_pro_member'),
    );
    verify(() => useCase(const NoParams())).called(1);
  });

  test('kode tak dikenal diabaikan', () async {
    when(() => useCase(const NoParams()))
        .thenAnswer((_) async => Right(progressWith()));

    await cubit.load();
    cubit.mergeUnlockedCodes(['kode_tidak_ada']);

    expect((cubit.state as MilestoneLoaded).progress.specialUnlocked, isEmpty);
  });

  test('applyOverlay memperbarui jumlah jadwal dan juz tanpa load ulang', () async {
    when(() => useCase(const NoParams())).thenAnswer(
      (_) async => const Right(
        MilestoneProgress(
          juzCompleted: 5,
          schedulesCompleted: 24,
          khatamCount: 0,
          longestStreakDays: 3,
        ),
      ),
    );

    await cubit.load();
    cubit.applyOverlay(
      const MilestoneOverlay(
        juzCompleted: 6,
        schedulesCompleted: 25,
        longestStreakDays: 4,
      ),
    );

    final progress = (cubit.state as MilestoneLoaded).progress;
    expect(progress.schedulesCompleted, 25);
    expect(progress.juzCompleted, 6);
    expect(progress.longestStreakDays, 4);
    expect(progress.khatamCount, 0);
    verify(() => useCase(const NoParams())).called(1);
  });

  test('applyOverlay sebelum load ditahan lalu diterapkan', () async {
    final pending = Completer<Either<Failure, MilestoneProgress>>();
    when(() => useCase(const NoParams())).thenAnswer((_) => pending.future);

    final loading = cubit.load();
    cubit.applyOverlay(const MilestoneOverlay(schedulesCompleted: 25));
    pending.complete(const Right(MilestoneProgress(schedulesCompleted: 20)));
    await loading;

    expect(
      (cubit.state as MilestoneLoaded).progress.schedulesCompleted,
      25,
    );
  });

  test('reset membuang progres lama dan mengabaikan load yang masih jalan', () async {
    final pending = Completer<Either<Failure, MilestoneProgress>>();
    when(() => useCase(const NoParams())).thenAnswer((_) => pending.future);

    final loading = cubit.load();
    cubit.reset();
    pending.complete(
      const Right(MilestoneProgress(schedulesCompleted: 25)),
    );
    await loading;

    expect(cubit.state, isA<MilestoneInitial>());
  });
}
