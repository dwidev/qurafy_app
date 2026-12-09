import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/network/error/failures.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/onboarding/data/datasources/location_onboarding_local_data_source.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/onboarding_permission_status.dart';
import 'package:qurafy_app/features/onboarding/domain/entities/user_timezone.dart';
import 'package:qurafy_app/features/onboarding/domain/repositories/onboarding_permission_repository.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/resolve_device_timezone_use_case.dart';
import 'package:qurafy_app/features/onboarding/domain/usecases/sync_device_timezone_use_case.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/location_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/location_permission_state.dart';
import 'package:qurafy_app/features/onboarding/presentation/pages/location_permission_page.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Cubit palsu yang tidak menyentuh platform agar state UI dapat diuji langsung.
class _FakeCubit extends Cubit<LocationPermissionState>
    implements LocationPermissionCubit {
  _FakeCubit(super.state);

  int allowCalls = 0;
  int skipCalls = 0;
  int locationTapCalls = 0;
  int notificationTapCalls = 0;
  int openSettingsCalls = 0;
  int refreshCalls = 0;

  @override
  Future<void> load() async {}

  @override
  Future<void> allow() async {
    allowCalls++;
  }

  @override
  Future<void> skipNotification() async {
    skipCalls++;
  }

  @override
  Future<void> onLocationTileTap() async {
    locationTapCalls++;
  }

  @override
  Future<void> onNotificationTileTap() async {
    notificationTapCalls++;
  }

  @override
  Future<void> openSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<void> refreshStatuses() async {
    refreshCalls++;
  }

  void emitState(LocationPermissionState next) => emit(next);
}

class _MockResolveTimezone extends Mock
    implements ResolveDeviceTimezoneUseCase {}

class _MockSyncTimezone extends Mock implements SyncDeviceTimezoneUseCase {}

class _MockLocalDataSource extends Mock
    implements LocationOnboardingLocalDataSource {}

class _RecordingPermissionRepository implements OnboardingPermissionRepository {
  OnboardingPermissionStatus locationStatus =
      OnboardingPermissionStatus.notRequested;
  OnboardingPermissionStatus notificationStatus =
      OnboardingPermissionStatus.notRequested;
  final List<String> calls = <String>[];

  @override
  Future<OnboardingPermissionStatus> checkLocationStatus() async =>
      locationStatus;

  @override
  Future<OnboardingPermissionStatus> checkNotificationStatus() async =>
      notificationStatus;

  @override
  Future<OnboardingPermissionStatus> requestLocation() async {
    calls.add('location');
    locationStatus = OnboardingPermissionStatus.granted;
    return locationStatus;
  }

  @override
  Future<OnboardingPermissionStatus> requestNotification() async {
    calls.add('notification');
    notificationStatus = OnboardingPermissionStatus.granted;
    return notificationStatus;
  }

  @override
  Future<bool> openSystemSettings() async {
    calls.add('settings');
    return true;
  }
}

/// Mengatur viewport tinggi agar semua elemen terjangkau untuk interaksi test.
void _useViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Mendaftarkan cubit ke `GetIt` lalu membungkus halaman dengan tema & l10n.
Widget _app(
  LocationPermissionCubit cubit, {
  VoidCallback? onDone,
  ThemeData? theme,
  double textScale = 1.0,
}) {
  final getIt = GetIt.I;
  if (getIt.isRegistered<LocationPermissionCubit>()) {
    getIt.unregister<LocationPermissionCubit>();
  }
  getIt.registerSingleton<LocationPermissionCubit>(cubit);
  addTearDown(() {
    if (getIt.isRegistered<LocationPermissionCubit>()) {
      getIt.unregister<LocationPermissionCubit>();
    }
  });

  return MaterialApp(
    locale: const Locale('id'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: theme ?? QurafyTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: LocationPermissionPage(onDone: onDone),
  );
}

void main() {
  testWidgets(
    'menampilkan Lokasi dan Notifikasi dalam satu QfSurfaceCard dengan CTA utama aksen datar',
    (tester) async {
      _useViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        _app(
          _FakeCubit(
            const LocationPermissionReady(
              timezone: 'Asia/Jakarta',
              locationStatus: OnboardingPermissionStatus.notRequested,
              notificationStatus: OnboardingPermissionStatus.notRequested,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(QfSurfaceCard), findsOneWidget);
      expect(find.text('Lokasi'), findsOneWidget);
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Belum diminta'), findsNWidgets(2));

      final cta = tester.widget<QfButton>(
        find.widgetWithText(QfButton, 'Izinkan akses').first,
      );
      expect(cta.variant, QfButtonVariant.primary);
      expect(cta.size, QfButtonSize.lg);
      expect(cta.expand, isTrue);

      final skip = tester.widget<QfButton>(
        find.widgetWithText(QfButton, 'Lewati notifikasi'),
      );
      expect(skip.variant, QfButtonVariant.secondary);
    },
  );

  testWidgets(
    'menampilkan keempat status izin (belum diminta, diizinkan, ditolak, ditolak permanen)',
    (tester) async {
      _useViewport(tester, const Size(390, 844));
      final cubit = _FakeCubit(
        const LocationPermissionReady(
          timezone: 'Asia/Jakarta',
          locationStatus: OnboardingPermissionStatus.granted,
          notificationStatus: OnboardingPermissionStatus.denied,
        ),
      );
      await tester.pumpWidget(_app(cubit));
      await tester.pumpAndSettle();

      expect(find.text('Diizinkan'), findsOneWidget);
      expect(find.text('Ditolak'), findsOneWidget);

      cubit.emitState(
        const LocationPermissionReady(
          timezone: 'Asia/Jakarta',
          locationStatus: OnboardingPermissionStatus.permanentlyDenied,
          notificationStatus: OnboardingPermissionStatus.notRequested,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ditolak permanen'), findsOneWidget);
      expect(find.text('Belum diminta'), findsOneWidget);
    },
  );

  testWidgets(
    'CTA utama memanggil allow() dan lewati memanggil skipNotification()',
    (tester) async {
      _useViewport(tester, const Size(390, 844));
      final cubit = _FakeCubit(
        const LocationPermissionReady(timezone: 'Asia/Jakarta'),
      );
      await tester.pumpWidget(_app(cubit));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(QfButton, 'Izinkan akses'));
      await tester.pumpAndSettle();
      expect(cubit.allowCalls, 1);

      await tester.tap(find.widgetWithText(QfButton, 'Lewati notifikasi'));
      await tester.pumpAndSettle();
      expect(cubit.skipCalls, 1);
    },
  );

  testWidgets(
    'saat lokasi ditolak permanen, CTA berubah menjadi Buka Pengaturan dan lewati disembunyikan',
    (tester) async {
      _useViewport(tester, const Size(390, 844));
      final cubit = _FakeCubit(
        const LocationPermissionReady(
          timezone: 'Asia/Jakarta',
          locationStatus: OnboardingPermissionStatus.permanentlyDenied,
          notificationStatus: OnboardingPermissionStatus.notRequested,
        ),
      );
      await tester.pumpWidget(_app(cubit));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(QfButton, 'Buka Pengaturan'), findsOneWidget);
      expect(find.widgetWithText(QfButton, 'Lewati notifikasi'), findsNothing);

      await tester.tap(find.widgetWithText(QfButton, 'Buka Pengaturan'));
      await tester.pumpAndSettle();
      expect(cubit.allowCalls, 1);
    },
  );

  testWidgets('navigasi selesai memanggil onDone saat state menjadi Done', (
    tester,
  ) async {
    _useViewport(tester, const Size(390, 844));
    var doneCount = 0;
    final cubit = _FakeCubit(
      const LocationPermissionReady(timezone: 'Asia/Jakarta'),
    );
    await tester.pumpWidget(_app(cubit, onDone: () => doneCount++));
    await tester.pumpAndSettle();

    cubit.emitState(const LocationPermissionDone());
    await tester.pump();

    expect(doneCount, 1);
  });

  testWidgets(
    'alur ujung-ke-ujung meminta lokasi dulu, lalu notifikasi, lalu memanggil onDone',
    (tester) async {
      _useViewport(tester, const Size(390, 844));
      final resolveTimezone = _MockResolveTimezone();
      final syncTimezone = _MockSyncTimezone();
      final localDataSource = _MockLocalDataSource();
      final repo = _RecordingPermissionRepository();

      when(() => resolveTimezone()).thenAnswer((_) async => 'Asia/Jakarta');
      when(() => syncTimezone()).thenAnswer(
        (_) async => const Right<Failure, UserTimezone>(
          UserTimezone(userId: 'user-1', timezone: 'Asia/Jakarta'),
        ),
      );
      when(() => localDataSource.markDone()).thenAnswer((_) async {});

      final cubit = LocationPermissionCubit(
        resolveTimezone,
        syncTimezone,
        localDataSource,
        repo,
      );

      var doneCalled = false;
      await tester.pumpWidget(_app(cubit, onDone: () => doneCalled = true));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(QfButton, 'Izinkan akses'));
      await tester.pump();
      await tester.pump();

      expect(repo.calls, ['location', 'notification']);
      expect(doneCalled, isTrue);
    },
  );

  testWidgets('menyegarkan status izin saat aplikasi kembali aktif (resumed)', (
    tester,
  ) async {
    _useViewport(tester, const Size(390, 844));
    final cubit = _FakeCubit(
      const LocationPermissionReady(timezone: 'Asia/Jakarta'),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(cubit.refreshCalls, 1);
  });

  testWidgets(
    'anti-slop: tanpa gradient, maksimal 3 ukuran teks bulat, aksen hanya di CTA utama',
    (tester) async {
      _useViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        _app(
          _FakeCubit(
            const LocationPermissionReady(
              timezone: 'Asia/Jakarta',
              locationStatus: OnboardingPermissionStatus.notRequested,
              notificationStatus: OnboardingPermissionStatus.notRequested,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final colors = QurafyTheme.light.extension<QurafyColors>()!;

      for (final box in tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(LocationPermissionPage),
          matching: find.byType(DecoratedBox),
        ),
      )) {
        final d = box.decoration;
        if (d is BoxDecoration) {
          expect(d.gradient, isNull, reason: 'tidak boleh ada gradient');
        }
      }

      for (final container in tester.widgetList<Container>(
        find.descendant(
          of: find.byType(LocationPermissionPage),
          matching: find.byType(Container),
        ),
      )) {
        final d = container.decoration;
        if (d is BoxDecoration) {
          expect(d.gradient, isNull, reason: 'tidak boleh ada gradient');
          for (final accentTone in [
            colors.accent,
            colors.accentSoft,
            colors.accentFaint,
            colors.accentDeep,
          ]) {
            expect(d.color, isNot(accentTone));
          }
        }
      }

      final fontSizes = <double>{};
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(LocationPermissionPage),
          matching: find.byType(Text),
        ),
      )) {
        final size = text.style?.fontSize;
        if (size != null) {
          expect(
            size % 1.0,
            0.0,
            reason: 'ukuran teks tidak boleh pecahan: $size',
          );
          fontSizes.add(size);
        }
      }
      expect(
        fontSizes.length,
        lessThanOrEqualTo(3),
        reason: 'maksimal 3 ukuran teks, ditemukan: $fontSizes',
      );
    },
  );

  testWidgets(
    'aksesibilitas: target sentuh minimal 44x44 dan aman di 320dp textScale 1.3 (light & dark)',
    (tester) async {
      _useViewport(tester, const Size(320, 640));

      for (final theme in [QurafyTheme.light, QurafyTheme.dark]) {
        await tester.pumpWidget(
          _app(
            _FakeCubit(
              const LocationPermissionReady(
                timezone: 'Asia/Jakarta',
                locationStatus: OnboardingPermissionStatus.permanentlyDenied,
                notificationStatus: OnboardingPermissionStatus.denied,
              ),
            ),
            theme: theme,
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final ctaSize = tester.getSize(
          find.widgetWithText(QfButton, 'Buka Pengaturan'),
        );
        expect(ctaSize.height, greaterThanOrEqualTo(44.0));
        expect(ctaSize.width, greaterThanOrEqualTo(44.0));

        final privacySize = tester.getSize(
          find.widgetWithText(TextButton, 'Kebijakan privasi'),
        );
        expect(privacySize.height, greaterThanOrEqualTo(44.0));
        expect(privacySize.width, greaterThanOrEqualTo(44.0));
      }
    },
  );

  testWidgets('sheet privasi terbuka dan memakai QfButton', (tester) async {
    _useViewport(tester, const Size(390, 900));
    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kebijakan privasi'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(QfButton, 'Mengerti'), findsOneWidget);
  });
}
