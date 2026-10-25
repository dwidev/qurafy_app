import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/location_permission_cubit.dart';
import 'package:qurafy_app/features/onboarding/presentation/cubit/location_permission_state.dart';
import 'package:qurafy_app/features/onboarding/presentation/pages/location_permission_page.dart';

/// Cubit yang tidak pernah menyentuh platform: state disuntik langsung.
class _FakeCubit extends Cubit<LocationPermissionState>
    implements LocationPermissionCubit {
  _FakeCubit(super.state);

  bool allowCalled = false;

  @override
  Future<void> load() async {}

  @override
  Future<void> allow() async {
    allowCalled = true;
  }
}

/// Halaman ini lebih tinggi dari viewport uji bawaan (600pt), sehingga CTA
/// berada di luar layar dan `tester.tap` tidak mengenai apa pun. Semua test
/// memakai viewport tinggi supaya seluruh halaman terjangkau.
void _useTallViewport(WidgetTester tester) {
  // dpr 1.0: ukuran fisik dibaca apa adanya sebagai ukuran logis.
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Halaman membuat cubit-nya sendiri lewat `getIt`, jadi fake-nya harus
/// didaftarkan di sana — bukan disuntik lewat `BlocProvider` di atas halaman.
Widget _app(_FakeCubit cubit) {
  final getIt = GetIt.I;
  if (getIt.isRegistered<LocationPermissionCubit>()) {
    getIt.unregister<LocationPermissionCubit>();
  }
  // `registerSingleton` (bukan factory) supaya halaman benar-benar memakai
  // instance fake yang sama dengan yang dipegang test.
  getIt.registerSingleton<LocationPermissionCubit>(cubit);
  addTearDown(() {
    if (getIt.isRegistered<LocationPermissionCubit>()) {
      getIt.unregister<LocationPermissionCubit>();
    }
  });

  return MaterialApp(
    theme: QurafyTheme.light,
    home: const LocationPermissionPage(),
  );
}

void main() {
  testWidgets('memakai QfSurfaceCard & QfButton, bukan dekorasi sendiri', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    // Kartu manfaat harus memakai primitif design system.
    expect(find.byType(QfSurfaceCard), findsOneWidget);

    // CTA memakai QfButton, bukan tombol gradasi buatan sendiri.
    final cta = tester.widget<QfButton>(
      find.widgetWithText(QfButton, 'Lanjutkan'),
    );
    expect(cta.variant, QfButtonVariant.primary);
    expect(cta.size, QfButtonSize.lg);
    expect(cta.expand, isTrue);
  });

  testWidgets('CTA dapat diketuk & memanggil allow()', (tester) async {
    _useTallViewport(tester);
    final cubit = _FakeCubit(
      const LocationPermissionReady(timezone: 'Asia/Jakarta'),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    expect(cubit.allowCalled, isTrue);
  });

  testWidgets('saat memproses, CTA nonaktif dan berlabel "Memproses…"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        _FakeCubit(
          const LocationPermissionReady(
            timezone: 'Asia/Jakarta',
            isProcessing: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cta = tester.widget<QfButton>(
      find.widgetWithText(QfButton, 'Memproses…'),
    );
    expect(cta.onPressed, isNull);
  });

  testWidgets('zona waktu tampil dari state', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeCubit(const LocationPermissionReady(timezone: 'Asia/Makassar')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Zona waktu: Asia/Makassar'), findsOneWidget);
  });

  testWidgets('tautan privasi punya area ketuk >= 48pt', (tester) async {
    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    final size = tester.getSize(
      find.widgetWithText(TextButton, 'Kebijakan privasi'),
    );

    // Versi lama memakai `tapTargetSize: shrinkWrap` + `minimumSize: Size.zero`
    // sehingga targetnya setinggi teks saja (jauh di bawah 48pt).
    expect(size.height, greaterThanOrEqualTo(48.0));
    expect(size.width, greaterThanOrEqualTo(48.0));
  });

  testWidgets('sheet privasi memakai QfButton', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kebijakan privasi'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(QfButton, 'Mengerti'), findsOneWidget);
  });

  testWidgets('tidak meluber di layar sempit (280pt)', (tester) async {
    tester.view.physicalSize = const Size(280, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        _FakeCubit(
          const LocationPermissionReady(timezone: 'America/Argentina/Salta'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
