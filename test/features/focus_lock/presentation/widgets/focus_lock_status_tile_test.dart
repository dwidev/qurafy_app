import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/focus_lock_status.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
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
import 'package:qurafy_app/features/focus_lock/presentation/widgets/focus_lock_status_tile.dart';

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
  late MockOpenFocusLockPermissionSettingsUseCase openSettings;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      const ReconcileFocusLockParams(hasActiveSession: false),
    );
    registerFallbackValue(
      const OpenFocusLockPermissionSettingsParams(
        FocusLockPermissionSettings.overlay,
      ),
    );
  });

  setUp(() {
    getConfig = MockGetFocusLockConfigUseCase();
    getStatus = MockGetFocusLockStatusUseCase();
    pickApps = MockPickFocusLockAppsUseCase();
    openSettings = MockOpenFocusLockPermissionSettingsUseCase();
  });

  /// Status yang dilaporkan platform, terpisah dari config tersimpan: di
  /// Android izin hanya berubah di Pengaturan sistem, jadi keduanya memang bisa
  /// berbeda.
  void stubPlatformStatus(
    String authStatus, {
    bool isShieldActive = false,
    bool isSelectionValid = true,
  }) {
    when(() => getStatus(any())).thenAnswer(
      (_) async => Right<Failure, FocusLockStatus>(
        FocusLockStatus(
          isShieldActive: isShieldActive,
          isSelectionValid: isSelectionValid,
          authStatus: authStatus,
        ),
      ),
    );
  }

  void stubConfig(FocusLockConfig? config) {
    when(() => getConfig(any()))
        .thenAnswer((_) async => Right<Failure, FocusLockConfig?>(config));
  }

  /// Membangun tile dengan state yang sudah dimuat.
  ///
  /// Platformnya dipaksa supaya cabang copy Android dan iOS dua-duanya teruji,
  /// dan `debugDefaultTargetPlatformOverride` dikembalikan **di dalam** badan
  /// test oleh pemanggilnya: `flutter_test` memeriksa variabel debug tepat
  /// sesudah badan test selesai, jadi `tearDown` sudah terlambat dan test-nya
  /// gagal dengan "foundation debug variable was changed by the test".
  ///
  /// Bloc dibuat di dalam badan test, bukan di `setUp`: stream-nya harus lahir
  /// di zona fake-async milik `testWidgets`, kalau tidak event-nya tidak pernah
  /// terkuras dan state tersangkut di `FocusLockLoading`.
  Future<void> pumpLoadedTile(
    WidgetTester tester, {
    required bool isAndroid,
  }) async {
    debugDefaultTargetPlatformOverride = isAndroid
        ? TargetPlatform.android
        : TargetPlatform.iOS;

    final bloc = FocusLockBloc(
      getConfig,
      getStatus,
      pickApps,
      MockApplyFocusLockUseCase(),
      MockReleaseFocusLockUseCase(),
      MockReconcileFocusLockUseCase(),
      openSettings,
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,

        theme: QurafyTheme.light,
        home: Scaffold(
          body: BlocProvider<FocusLockBloc>.value(
            value: bloc,
            child: const FocusLockStatusTile(),
          ),
        ),
      ),
    );

    bloc.add(const FocusLockLoadRequested());
    await tester.pumpAndSettle();
  }

  group('Android', () {
    testWidgets('izin overlay belum ada: dijelaskan dan ditawarkan', (
      tester,
    ) async {
      stubConfig(
        const FocusLockConfig(authStatus: FocusLockAuthStatus.notDetermined),
      );

      try {
        await pumpLoadedTile(tester, isAndroid: true);

        expect(find.text('Kunci Aplikasi'), findsOneWidget);
        expect(
          find.text('Izin tampil di atas aplikasi lain diperlukan'),
          findsOneWidget,
        );
        // Baris Jangan Ganggu punya tombol "Izinkan" sendiri, jadi yang dicari
        // di sini tombol izin overlay-nya, bukan teksnya.
        expect(
          find.descendant(
            of: find.byKey(FocusLockStatusTile.overlayActionKey),
            matching: find.text('Izinkan'),
          ),
          findsOneWidget,
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('izin yang baru diberikan di Pengaturan langsung terbaca', (
      tester,
    ) async {
      // Skenario yang sebenarnya: config tersimpan masih bilang belum pernah
      // memberi izin, sementara platform sudah. Yang menang harus platform,
      // kalau tidak kartu ini terus menampilkan "Izinkan" sesudah user
      // menyalakan izinnya sendiri di Pengaturan Android.
      stubConfig(
        const FocusLockConfig(authStatus: FocusLockAuthStatus.notDetermined),
      );
      stubPlatformStatus(FocusLockAuthStatus.approved);

      try {
        await pumpLoadedTile(tester, isAndroid: true);

        expect(find.text('Perlu izin overlay.'), findsNothing);
        expect(find.text('Diizinkan'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('tombol izin membuka Pengaturan, bukan picker', (tester) async {
      stubConfig(
        const FocusLockConfig(authStatus: FocusLockAuthStatus.notDetermined),
      );
      when(() => openSettings(any()))
          .thenAnswer((_) async => const Right(null));

      try {
        await pumpLoadedTile(tester, isAndroid: true);
        await tester.tap(find.byKey(FocusLockStatusTile.overlayActionKey));
        await tester.pumpAndSettle();

        verify(
          () => openSettings(
            const OpenFocusLockPermissionSettingsParams(
              FocusLockPermissionSettings.overlay,
            ),
          ),
        ).called(1);
        verifyNever(() => pickApps(any()));
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('izin sudah ada: tidak ada yang perlu dipilih lagi', (
      tester,
    ) async {
      stubConfig(
        const FocusLockConfig(authStatus: FocusLockAuthStatus.approved),
      );
      stubPlatformStatus(FocusLockAuthStatus.approved);

      try {
        await pumpLoadedTile(tester, isAndroid: true);

        expect(find.text('Siap mengunci aplikasi'), findsOneWidget);
        // Android mengunci semua aplikasi lain sekaligus, jadi tidak ada layar
        // pemilihan yang perlu ditawarkan. Tombolnya berubah jadi penanda mati,
        // bukan hilang.
        expect(find.text('Diizinkan'), findsOneWidget);
        expect(find.text('Pilih Aplikasi'), findsNothing);

        final button = tester.widget<TextButton>(
          find.byKey(FocusLockStatusTile.overlayActionKey),
        );
        expect(button.onPressed, isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('iOS', () {
    testWidgets('menampilkan jumlah aplikasi, bukan namanya', (tester) async {
      stubConfig(
        const FocusLockConfig(
          selectionBlob: 'QUJD',
          authStatus: FocusLockAuthStatus.approved,
          blockedCount: 2,
        ),
      );

      try {
        await pumpLoadedTile(tester, isAndroid: false);

        expect(find.text('2 aplikasi siap dikunci'), findsOneWidget);
        expect(find.text('Pilih Aplikasi'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('belum memilih tampil sebagai ajakan, bukan error', (
      tester,
    ) async {
      stubConfig(null);

      try {
        await pumpLoadedTile(tester, isAndroid: false);

        expect(find.text('Belum ada aplikasi dipilih'), findsOneWidget);
        expect(find.text('Pilih Aplikasi'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('verifikasi versi minimum dijelaskan sebagai batasan', (
      tester,
    ) async {
      stubConfig(
        const FocusLockConfig(authStatus: FocusLockAuthStatus.unsupported),
      );

      try {
        await pumpLoadedTile(tester, isAndroid: false);

        expect(find.text('Versi iOS belum didukung'), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('tombol pilih mengirim event ke BLoC', (tester) async {
      stubConfig(null);
      when(
        () => pickApps(any()),
      ).thenAnswer((_) async => const Right<Failure, FocusLockConfig?>(null));

      try {
        await pumpLoadedTile(tester, isAndroid: false);
        await tester.tap(find.text('Pilih Aplikasi'));
        await tester.pumpAndSettle();

        verify(() => pickApps(any())).called(1);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });
}
