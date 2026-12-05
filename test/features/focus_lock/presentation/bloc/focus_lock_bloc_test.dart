import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/usecase/usecase.dart';
import 'package:qurafy_app/features/focus_lock/domain/entities/focus_lock_config.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/apply_focus_lock_use_case.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/get_focus_lock_config_use_case.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/get_focus_lock_status_use_case.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/open_focus_lock_permission_settings_use_case.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/pick_focus_lock_apps_use_case.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/reconcile_focus_lock_use_case.dart';
import 'package:qurafy_app/features/focus_lock/domain/usecases/release_focus_lock_use_case.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_bloc.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_event.dart';
import 'package:qurafy_app/features/focus_lock/presentation/bloc/focus_lock_state.dart';

class MockGetFocusLockConfigUseCase extends Mock
    implements GetFocusLockConfigUseCase {}

class MockGetFocusLockStatusUseCase extends Mock
    implements GetFocusLockStatusUseCase {}

class MockPickFocusLockAppsUseCase extends Mock
    implements PickFocusLockAppsUseCase {}

class MockApplyFocusLockUseCase extends Mock implements ApplyFocusLockUseCase {}

class MockReleaseFocusLockUseCase extends Mock
    implements ReleaseFocusLockUseCase {}

class MockReconcileFocusLockUseCase extends Mock
    implements ReconcileFocusLockUseCase {}

class MockOpenFocusLockPermissionSettingsUseCase extends Mock
    implements OpenFocusLockPermissionSettingsUseCase {}

void main() {
  late MockGetFocusLockConfigUseCase getConfig;
  late MockGetFocusLockStatusUseCase getStatus;
  late MockPickFocusLockAppsUseCase pickApps;
  late MockApplyFocusLockUseCase apply;
  late MockReleaseFocusLockUseCase release;
  late MockReconcileFocusLockUseCase reconcile;

  // Status yang dilaporkan platform. Izin hanya bisa diubah user di Pengaturan
  // sistem, jadi nilai inilah yang menang atas config tersimpan.
  const platformStatus = FocusLockStatus(
    isShieldActive: false,
    isSelectionValid: true,
    authStatus: FocusLockAuthStatus.approved,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      const ReconcileFocusLockParams(hasActiveSession: false),
    );
  });

  setUp(() {
    getConfig = MockGetFocusLockConfigUseCase();
    getStatus = MockGetFocusLockStatusUseCase();
    pickApps = MockPickFocusLockAppsUseCase();
    when(() => getStatus(any())).thenAnswer(
      (_) async => const Right<Failure, FocusLockStatus>(platformStatus),
    );
    apply = MockApplyFocusLockUseCase();
    release = MockReleaseFocusLockUseCase();
    reconcile = MockReconcileFocusLockUseCase();
  });

  FocusLockBloc build() => FocusLockBloc(
    getConfig,
    getStatus,
    pickApps,
    apply,
    release,
    reconcile,
    MockOpenFocusLockPermissionSettingsUseCase(),
  );

  const storedConfig = FocusLockConfig(
    selectionBlob: 'QUJD',
    authStatus: FocusLockAuthStatus.approved,
    blockedCount: 2,
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'memuat config tersimpan lalu siap',
    build: build,
    setUp: () {
      when(() => getConfig(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockConfig?>(storedConfig),
      );
    },
    act: (bloc) => bloc.add(const FocusLockLoadRequested()),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockReady(
        config: storedConfig,
        authStatus: FocusLockAuthStatus.approved,
      ),
    ],
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'pilih aplikasi yang dibatalkan mempertahankan pilihan lama',
    build: build,
    setUp: () {
      when(
        () => pickApps(any()),
      ).thenAnswer((_) async => const Right<Failure, FocusLockConfig?>(null));
      when(() => getConfig(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockConfig?>(storedConfig),
      );
    },
    act: (bloc) => bloc.add(const FocusLockAppsPickRequested()),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockReady(
        config: storedConfig,
        authStatus: FocusLockAuthStatus.approved,
      ),
    ],
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'pilihan aplikasi baru langsung jadi state siap',
    build: build,
    setUp: () {
      when(() => pickApps(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockConfig?>(storedConfig),
      );
    },
    act: (bloc) => bloc.add(const FocusLockAppsPickRequested()),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockReady(
        config: storedConfig,
        authStatus: FocusLockAuthStatus.approved,
      ),
    ],
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'status platform menang atas izin yang tersimpan di config',
    build: build,
    setUp: () {
      when(() => getStatus(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockStatus>(
          FocusLockStatus(
            isShieldActive: false,
            isSelectionValid: true,
            authStatus: FocusLockAuthStatus.approved,
          ),
        ),
      );
      when(() => getConfig(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockConfig?>(
          FocusLockConfig(authStatus: FocusLockAuthStatus.notDetermined),
        ),
      );
    },
    act: (bloc) => bloc.add(const FocusLockLoadRequested()),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockReady(
        config: FocusLockConfig(authStatus: FocusLockAuthStatus.notDetermined),
        authStatus: FocusLockAuthStatus.approved,
      ),
    ],
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'kegagalan native jadi FocusLockFailure',
    build: build,
    setUp: () {
      when(() => apply(any())).thenAnswer(
        (_) async => const Left<Failure, bool>(
          PlatformFailure(message: 'Izin ditolak.', code: 'AUTH_DENIED'),
        ),
      );
    },
    act: (bloc) => bloc.add(const FocusLockApplyRequested()),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockFailure('Izin ditolak.', code: 'AUTH_DENIED'),
    ],
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'rekonsiliasi dengan selection tidak valid tidak memasang shield',
    build: build,
    setUp: () {
      when(() => reconcile(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockReconcileAction>(
          FocusLockReconcileAction.selectionInvalid,
        ),
      );
      when(() => getConfig(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockConfig?>(storedConfig),
      );
    },
    act: (bloc) =>
        bloc.add(const FocusLockReconcileRequested(hasActiveSession: true)),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockReady(
        config: storedConfig,
        authStatus: FocusLockAuthStatus.approved,
        isShieldActive: true,
        isSelectionValid: false,
      ),
    ],
    verify: (_) => verifyNever(() => apply(any())),
  );

  blocTest<FocusLockBloc, FocusLockState>(
    'rekonsiliasi melepas shield yatim dan menandainya tidak aktif',
    build: build,
    setUp: () {
      when(() => reconcile(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockReconcileAction>(
          FocusLockReconcileAction.released,
        ),
      );
      when(() => getConfig(any())).thenAnswer(
        (_) async => const Right<Failure, FocusLockConfig?>(storedConfig),
      );
    },
    act: (bloc) =>
        bloc.add(const FocusLockReconcileRequested(hasActiveSession: false)),
    expect: () => [
      const FocusLockLoading(),
      const FocusLockReady(
        config: storedConfig,
        authStatus: FocusLockAuthStatus.approved,
      ),
    ],
  );
}
