import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/features/onboarding/data/datasources/location_onboarding_local_data_source.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/onboarding_permission_status.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/user_timezone.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_permission_repository.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/resolve_device_timezone_use_case.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/sync_device_timezone_use_case.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/location_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/location_permission_state.dart';

class _MockResolveTimezone extends Mock
    implements ResolveDeviceTimezoneUseCase {}

class _MockSyncTimezone extends Mock implements SyncDeviceTimezoneUseCase {}

class _MockLocalDataSource extends Mock
    implements LocationOnboardingLocalDataSource {}

/// Repository izin palsu yang mencatat urutan pemanggilan untuk diuji.
class _FakePermissionRepository implements OnboardingPermissionRepository {
  OnboardingPermissionStatus locationStatus;
  OnboardingPermissionStatus notificationStatus;
  OnboardingPermissionStatus nextLocationResult;
  OnboardingPermissionStatus nextNotificationResult;
  Completer<OnboardingPermissionStatus>? locationCompleter;
  Completer<OnboardingPermissionStatus>? notificationCompleter;
  void Function()? onOpenSettings;

  final List<String> events = <String>[];
  int locationRequestCount = 0;
  int notificationRequestCount = 0;
  int openSettingsCount = 0;

  _FakePermissionRepository({
    this.locationStatus = OnboardingPermissionStatus.notRequested,
    this.notificationStatus = OnboardingPermissionStatus.notRequested,
    this.nextLocationResult = OnboardingPermissionStatus.granted,
    this.nextNotificationResult = OnboardingPermissionStatus.granted,
  });

  @override
  Future<OnboardingPermissionStatus> checkLocationStatus() async =>
      locationStatus;

  @override
  Future<OnboardingPermissionStatus> checkNotificationStatus() async =>
      notificationStatus;

  @override
  Future<OnboardingPermissionStatus> requestLocation() async {
    events.add('requestLocation');
    locationRequestCount++;
    if (locationCompleter != null) {
      locationStatus = await locationCompleter!.future;
      return locationStatus;
    }
    locationStatus = nextLocationResult;
    return locationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> requestNotification() async {
    events.add('requestNotification');
    notificationRequestCount++;
    if (notificationCompleter != null) {
      notificationStatus = await notificationCompleter!.future;
      return notificationStatus;
    }
    notificationStatus = nextNotificationResult;
    return notificationStatus;
  }

  @override
  Future<bool> openSystemSettings() async {
    events.add('openSystemSettings');
    openSettingsCount++;
    onOpenSettings?.call();
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockResolveTimezone resolveTimezone;
  late _MockSyncTimezone syncTimezone;
  late _MockLocalDataSource localDataSource;

  setUp(() {
    resolveTimezone = _MockResolveTimezone();
    syncTimezone = _MockSyncTimezone();
    localDataSource = _MockLocalDataSource();

    when(() => resolveTimezone()).thenAnswer((_) async => 'Asia/Jakarta');
    when(() => syncTimezone()).thenAnswer(
      (_) async => const Right<Failure, UserTimezone>(
        UserTimezone(userId: 'user-1', timezone: 'Asia/Jakarta'),
      ),
    );
    when(() => localDataSource.markDone()).thenAnswer((_) async {});
  });

  /// Membuat cubit dan menunggu pemuatan status awal selesai.
  Future<LocationPermissionCubit> createReadyCubit(
    _FakePermissionRepository repo,
  ) async {
    final cubit = LocationPermissionCubit(
      resolveTimezone,
      syncTimezone,
      localDataSource,
      repo,
    );
    await Future<void>.delayed(Duration.zero);
    return cubit;
  }

  test('urutan minta izin: lokasi dulu, sinkron timezone, lalu notifikasi, lalu selesai', () async {
    final repo = _FakePermissionRepository();
    when(() => syncTimezone()).thenAnswer((_) async {
      repo.events.add('syncTimezone');
      return const Right<Failure, UserTimezone>(
        UserTimezone(userId: 'user-1', timezone: 'Asia/Jakarta'),
      );
    });
    when(() => localDataSource.markDone()).thenAnswer((_) async {
      repo.events.add('markDone');
    });

    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.allow();

    expect(repo.events, [
      'requestLocation',
      'syncTimezone',
      'requestNotification',
      'markDone',
    ]);
    expect(cubit.state, const LocationPermissionDone());
  });

  test('lokasi wajib: bila lokasi ditolak, notifikasi tidak diminta dan belum selesai', () async {
    final repo = _FakePermissionRepository(
      nextLocationResult: OnboardingPermissionStatus.denied,
    );
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.allow();

    expect(repo.locationRequestCount, 1);
    expect(repo.notificationRequestCount, 0);
    verifyNever(() => localDataSource.markDone());
    expect(
      cubit.state,
      const LocationPermissionReady(
        timezone: 'Asia/Jakarta',
        locationStatus: OnboardingPermissionStatus.denied,
        notificationStatus: OnboardingPermissionStatus.notRequested,
      ),
    );
  });

  test('skip notifikasi saat lokasi sudah diizinkan langsung menyelesaikan tanpa minta notifikasi', () async {
    final repo = _FakePermissionRepository(
      locationStatus: OnboardingPermissionStatus.granted,
      notificationStatus: OnboardingPermissionStatus.notRequested,
    );
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.skipNotification();

    expect(repo.locationRequestCount, 0);
    expect(repo.notificationRequestCount, 0);
    verify(() => localDataSource.markDone()).called(1);
    expect(cubit.state, const LocationPermissionDone());
  });

  test('skip notifikasi saat lokasi belum diminta hanya meminta lokasi lalu selesai', () async {
    final repo = _FakePermissionRepository(
      nextLocationResult: OnboardingPermissionStatus.granted,
    );
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.skipNotification();

    expect(repo.locationRequestCount, 1);
    expect(repo.notificationRequestCount, 0);
    verify(() => localDataSource.markDone()).called(1);
    expect(cubit.state, const LocationPermissionDone());
  });

  test(
    'lokasi ditolak permanen membuka pengaturan dan menyegarkan status',
    () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.permanentlyDenied,
        notificationStatus: OnboardingPermissionStatus.notRequested,
      );
      repo.onOpenSettings = () {
        repo.locationStatus = OnboardingPermissionStatus.granted;
      };
      final cubit = await createReadyCubit(repo);
      addTearDown(cubit.close);

      await cubit.allow();

      expect(repo.openSettingsCount, 1);
      expect(repo.locationRequestCount, 0);
      expect(
        cubit.state,
        const LocationPermissionReady(
          timezone: 'Asia/Jakarta',
          locationStatus: OnboardingPermissionStatus.granted,
          notificationStatus: OnboardingPermissionStatus.notRequested,
        ),
      );
      verify(() => syncTimezone()).called(1);
    },
  );

  test('notifikasi ditolak permanen saat baris diketuk membuka pengaturan tanpa dialog ulang', () async {
    final repo = _FakePermissionRepository(
      locationStatus: OnboardingPermissionStatus.granted,
      notificationStatus: OnboardingPermissionStatus.permanentlyDenied,
    );
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.onNotificationTileTap();

    expect(repo.openSettingsCount, 1);
    expect(repo.notificationRequestCount, 0);
  });

  test('tidak ada request ganda saat allow dipanggil berulang ketika masih memproses', () async {
    final completer = Completer<OnboardingPermissionStatus>();
    final repo = _FakePermissionRepository()..locationCompleter = completer;
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    final first = cubit.allow();
    final second = cubit.allow();
    await cubit.refreshStatuses();

    completer.complete(OnboardingPermissionStatus.granted);
    await Future.wait([first, second]);

    expect(repo.locationRequestCount, 1);
    expect(repo.notificationRequestCount, 1);
    expect(cubit.state, const LocationPermissionDone());
  });

  test('tidak meminta notifikasi ulang bila status sudah granted (Android <= 12) atau permanentlyDenied', () async {
    final repo = _FakePermissionRepository(
      locationStatus: OnboardingPermissionStatus.notRequested,
      notificationStatus: OnboardingPermissionStatus.granted,
    );
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.allow();

    expect(repo.locationRequestCount, 1);
    expect(repo.notificationRequestCount, 0);
    expect(cubit.state, const LocationPermissionDone());
  });

  test('bila notifikasi ditolak setelah lokasi diizinkan, status terbarui dan CTA lanjutkan menyelesaikan alur', () async {
    final repo = _FakePermissionRepository(
      nextLocationResult: OnboardingPermissionStatus.granted,
      nextNotificationResult: OnboardingPermissionStatus.permanentlyDenied,
    );
    final cubit = await createReadyCubit(repo);
    addTearDown(cubit.close);

    await cubit.allow();

    expect(
      cubit.state,
      const LocationPermissionReady(
        timezone: 'Asia/Jakarta',
        locationStatus: OnboardingPermissionStatus.granted,
        notificationStatus: OnboardingPermissionStatus.permanentlyDenied,
      ),
    );
    verifyNever(() => localDataSource.markDone());

    await cubit.allow();

    expect(repo.locationRequestCount, 1);
    expect(repo.notificationRequestCount, 1);
    verify(() => localDataSource.markDone()).called(1);
    expect(cubit.state, const LocationPermissionDone());
  });

  test(
    'refreshStatuses memperbarui status dari pengaturan saat app resume',
    () async {
      final repo = _FakePermissionRepository(
        locationStatus: OnboardingPermissionStatus.permanentlyDenied,
        notificationStatus: OnboardingPermissionStatus.denied,
      );
      final cubit = await createReadyCubit(repo);
      addTearDown(cubit.close);

      repo.locationStatus = OnboardingPermissionStatus.granted;
      repo.notificationStatus = OnboardingPermissionStatus.granted;

      await cubit.refreshStatuses();

      expect(
        cubit.state,
        const LocationPermissionReady(
          timezone: 'Asia/Jakarta',
          locationStatus: OnboardingPermissionStatus.granted,
          notificationStatus: OnboardingPermissionStatus.granted,
        ),
      );
      verify(() => syncTimezone()).called(1);
    },
  );
}
