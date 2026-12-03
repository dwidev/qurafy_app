import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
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
  tester.view.physicalSize = const Size(400, 1200);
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
    locale: const Locale('id'),

    supportedLocales: AppLocalizations.supportedLocales,

    localizationsDelegates: AppLocalizations.localizationsDelegates,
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

    // Kartu memakai primitif design system — tidak ada satu pun
    // `BoxDecoration` kartu yang ditulis sendiri di sini.
    expect(find.byType(QfSurfaceCard), findsOneWidget);

    // CTA memakai QfButton, bukan tombol gradasi buatan sendiri.
    final cta = tester.widget<QfButton>(
      find.widgetWithText(QfButton, 'Lanjutkan'),
    );
    // `dark`, bukan `primary` hijau: CTA utama aplikasi ini memakai varian
    // gelap (Buat Habit, Home kosong, Pemberitahuan), dan halaman ini tidak
    // ingin menambah nada hijau sama sekali.
    expect(cta.variant, QfButtonVariant.dark);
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

  testWidgets('hanya CTA yang memakai aksen hijau', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    final colors = QurafyTheme.light.extension<QurafyColors>()!;

    // Kumpulkan setiap warna yang benar-benar dipakai sebagai latar atau teks.
    final used = <Color>{};

    for (final container in tester.widgetList<Container>(
      find.descendant(
        of: find.byType(LocationPermissionPage),
        matching: find.byType(Container),
      ),
    )) {
      final d = container.decoration;
      if (d is BoxDecoration) {
        if (d.color != null) used.add(d.color!);
        if (d.gradient != null) used.addAll(d.gradient!.colors);
      }
    }

    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(LocationPermissionPage),
        matching: find.byType(Text),
      ),
    )) {
      final c = text.style?.color;
      if (c != null) used.add(c);
    }

    // Nada turunan aksen tidak boleh muncul lagi. Sebelumnya ketiganya dipakai
    // di kotak ikon, latar header, dan lencana — sehingga seluruh halaman
    // hijau dan tombol utama kehilangan penekanan.
    for (final green in [
      colors.accentFaint,
      colors.accentSoft,
      colors.accentDeep,
    ]) {
      expect(
        used.contains(green),
        isFalse,
        reason:
            'nada aksen $green masih dipakai di luar CTA — halaman jadi penuh '
            'hijau sehingga tidak ada yang menonjol',
      );
    }
  });

  testWidgets('menyatakan data yang dipakai dan yang tidak', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    // Satu yang dipakai, dua yang tidak dilakukan — masing-masing dengan
    // keterangan pendukung, bukan label telanjang.
    expect(find.text('Zona waktu'), findsOneWidget);
    expect(find.text('Titik lokasi'), findsOneWidget);
    expect(find.text('Data yang disimpan'), findsOneWidget);

    // Halaman ini tidak memakai penanda centang/silang: kalimatnya sendiri
    // sudah menyatakan mana yang dipakai dan mana yang tidak.
    expect(find.byIcon(LucideIcons.check), findsNothing);
    expect(find.byIcon(LucideIcons.minus), findsNothing);
  });

  testWidgets('terpusat dengan logo Qurafy, gaya halaman form', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(_FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta'))),
    );
    await tester.pumpAndSettle();

    // Logo merek tampil, tanpa tulisan nama di bawahnya.
    expect(find.byType(Image), findsWidgets);
    expect(find.text('Qurafy'), findsNothing);

    // Judul dan subjudul rata tengah.
    final title = tester.widget<Text>(find.text('Aktifkan lokasi'));
    expect(title.textAlign, TextAlign.center);

    // Font tetap Inter 22/w600 seperti judul halaman form — bukan Lora.
    final style = title.style!;
    expect(style.fontFamily, 'Inter');
    expect(style.fontSize, 22.0);

    // Blok isi simetris terhadap layar: jarak atas logo dan jarak bawah
    // catatan kaki harus berimbang.
    final logo = tester.getRect(find.byType(Image).first);
    final footnote = tester.getRect(find.text('Kebijakan privasi'));
    final gapAbove = logo.top;
    final gapBelow = 900.0 - footnote.bottom;
    expect(
      (gapAbove - gapBelow).abs(),
      lessThan(60.0),
      reason:
          'isi tidak terpusat: jarak atas ${gapAbove.toStringAsFixed(0)} vs '
          'jarak bawah ${gapBelow.toStringAsFixed(0)}',
    );
  });

  testWidgets('tombol utama terlihat tanpa menggulir di layar umum', (
    tester,
  ) async {
    // Regresi yang pernah terjadi: isi bertumpuk membuat halaman setinggi
    // ~1100pt sehingga CTA jatuh di bawah lipatan.
    for (final size in [const Size(375, 667), const Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        _app(
          _FakeCubit(const LocationPermissionReady(timezone: 'Asia/Jakarta')),
        ),
      );
      await tester.pumpAndSettle();

      final cta = find.widgetWithText(QfButton, 'Lanjutkan');
      expect(
        tester.getRect(cta).bottom,
        lessThanOrEqualTo(size.height),
        reason: 'CTA di bawah lipatan pada ${size.width}x${size.height}',
      );
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
