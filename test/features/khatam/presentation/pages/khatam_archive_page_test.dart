import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam/domain/entities/khatam_archive.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/export_khatam_archives_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_khatam_archive_share_summary_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_khatam_archive_use_case.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/get_khatam_archives_use_case.dart';
import 'package:qurafy_app/features/khatam/presentation/bloc/khatam_archive/khatam_archive_bloc.dart';
import 'package:qurafy_app/features/khatam/presentation/pages/khatam_archive_page.dart';
import 'package:qurafy_app/features/subscription/presentation/cubit/entitlement_cubit.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';

import '../../../../helpers/test_locale_cubit.dart';
import '../../../subscription/helpers/entitlement_test_helpers.dart';
import '../bloc/fakes/fake_khatam_repository.dart';
import '../bloc/fakes/fake_subscription_repository.dart';

void main() {
  final sl = GetIt.I;

  setUpAll(() async {
    // Kartu arsip memformat tanggal dengan locale id_ID.
    await initializeDateFormatting('id_ID');
  });

  tearDown(() async {
    await sl.reset();
  });

  /// Daftarkan **hanya** yang dibaca layar ini dari `getIt`:
  /// `KhatamArchiveBloc` (dibuat oleh `KhatamArchivePage`) dan
  /// `EntitlementCubit` (dibaca `QfProFeatureWrapper` di kaki daftar).
  ///
  /// BLoC dirakit dari use case asli di atas [FakeKhatamRepository], bukan
  /// mock use case — supaya pemetaan repository → state ikut teruji.
  void registerDependencies(FakeKhatamRepository repo) {
    sl.registerFactory<KhatamArchiveBloc>(
      () => KhatamArchiveBloc(
        GetKhatamArchivesUseCase(repo),
        GetKhatamArchiveUseCase(repo),
        ExportKhatamArchivesUseCase(repo),
        GetKhatamArchiveShareSummaryUseCase(repo),
      ),
    );
    sl.registerFactory<EntitlementCubit>(
      () => buildEntitlementCubit(FakeSubscriptionRepository()),
    );
  }

  /// Dua arsip selesai — cukup untuk memicu kartu ringkasan agregat (yang
  /// hanya muncul bila ada > 1 arsip).
  FakeKhatamRepository repoWithTwoArchives() {
    return FakeKhatamRepository()
      ..archives = [
        sampleArchive(
          planId: 'plan-1',
          title: 'Khatam Ramadhan',
          totalDays: 30,
          totalReadingSeconds: 45000,
          pagesRead: 604,
          adjustmentCount: 2,
        ),
        sampleArchive(
          planId: 'plan-2',
          title: 'Khatam Keluarga',
          startDate: DateTime(2026, 7, 1),
          completedAt: DateTime.utc(2026, 7, 30),
          totalDays: 29,
          totalReadingSeconds: 36000,
          pagesRead: 604,
        ),
      ];
  }

  /// Layar arsip selebar [width] pt (default: logis 390 pt, iPhone 12/13/14).
  ///
  /// `EntitlementCubit` disediakan lewat `BlocProvider` di bawah `MaterialApp`,
  /// meniru `MultiBlocProvider` di akar `main.dart` — `QfProFeatureWrapper`
  /// (tombol ekspor) membacanya dengan `context.watch`.
  Future<void> pumpPage(
    WidgetTester tester, {
    double width = 390.0,
    double height = 844.0,
  }) async {
    tester.view.physicalSize = Size(width * 3.0, height * 3.0);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: buildTestLocaleCubit(),
        child: BlocProvider<EntitlementCubit>.value(
          value: sl<EntitlementCubit>(),
          child: MaterialApp(
            locale: const Locale('id'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: QurafyTheme.light,
            home: const KhatamArchivePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('arsip selesai tampil lengkap: judul, ringkasan, metrik', (
    tester,
  ) async {
    final repo = repoWithTwoArchives();
    registerDependencies(repo);

    await pumpPage(tester);

    // Repository benar-benar dipanggil untuk halaman pertama.
    expect(repo.getArchivesCalls, 1);
    expect(repo.lastArchivesPage, 1);

    // 1. Judul seksi + keterangannya.
    expect(find.text('Perjalanan yang telah selesai'), findsOneWidget);
    expect(
      find.text(
        'Setiap khatam yang sudah kamu tuntaskan, tersimpan di satu tempat.',
      ),
      findsOneWidget,
    );

    // 2. Kedua arsip dirender sebagai kartu (bukan hanya salah satunya).
    expect(find.text('Khatam Ramadhan'), findsOneWidget);
    expect(find.text('Khatam Keluarga'), findsOneWidget);

    // 3. Kartu ringkasan agregat: label + jumlah arsip.
    expect(find.text('Total perjalanan'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('khatam selesai'), findsOneWidget);

    // Halaman tanpa galat render.
    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu agregat menjumlah halaman & hari dari kedua arsip', (
    tester,
  ) async {
    final repo = repoWithTwoArchives();
    registerDependencies(repo);

    await pumpPage(tester);

    // Label metrik ringkasan hadir…
    expect(find.text('Halaman dibaca'), findsOneWidget);
    expect(find.text('Hari membaca'), findsOneWidget);
    expect(find.text('Jam membaca'), findsOneWidget);
    expect(find.text('Rata-rata hari'), findsOneWidget);

    // …dengan angka yang benar-benar dijumlahkan dari arsip.
    // 604 + 604 halaman, 30 + 29 hari, (45.000 + 36.000) s = 22,5 jam,
    // rata-rata (30 + 29) / 2 = 29,5 → dibulatkan 30.
    expect(find.text('1208'), findsOneWidget);
    expect(find.text('59'), findsOneWidget);
    expect(find.text('22,5'), findsOneWidget);
    // Angka "30" juga dipakai metrik "Hari" kartu arsip pertama, jadi dicari
    // lewat sel metriknya: nilai tepat DI ATAS label "Rata-rata hari".
    expect(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Rata-rata hari'),
              matching: find.byType(Column),
            )
            .first,
        matching: find.text('30'),
      ),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('metrik kartu arsip per item: Halaman & Surah awal', (
    tester,
  ) async {
    final repo = repoWithTwoArchives();
    registerDependencies(repo);

    await pumpPage(tester);

    // Setiap kartu arsip membawa empat metrik yang sama; dua arsip berarti
    // tiap label muncul dua kali.
    expect(find.text('Halaman'), findsNWidgets(2));
    expect(find.text('Surah awal'), findsNWidgets(2));
    expect(find.text('Hari'), findsNWidgets(2));
    expect(find.text('Waktu baca'), findsNWidgets(2));

    // Nilai per arsip: 604 halaman & surah awal Al-Fatihah.
    expect(find.text('604'), findsNWidgets(2));
    expect(find.text('Al-Fatihah'), findsNWidgets(2));
    // 45.000 s → 12,5 jam; 36.000 s → 10,0 jam (desimal memakai koma).
    expect(find.text('12,5 jam'), findsOneWidget);
    expect(find.text('10,0 jam'), findsOneWidget);

    // Catatan penyesuaian target hanya muncul pada arsip yang memilikinya.
    expect(find.text('Target disesuaikan 2×'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('rentang tanggal di kartu memakai locale id_ID', (tester) async {
    final repo = repoWithTwoArchives();
    registerDependencies(repo);

    await pumpPage(tester);

    // 6 Sep 2026 — 6 Okt 2026 (completedAt UTC dikonversi ke waktu lokal).
    expect(find.textContaining('2026'), findsNWidgets(2));

    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu arsip bertahan di lebar ponsel sempit (390 pt)', (
    tester,
  ) async {
    // 1170 × 2532 fisik @ 3.0 → 390 × 844 logis: ponsel modern paling sempit
    // yang masih umum, tempat teks panjang & grid metrik paling mudah meluber.
    final repo = FakeKhatamRepository()
      ..archives = [
        // Judul panjang tanpa spasi — kasus terburuk untuk `Text` di dalam
        // `Row`, karena tak ada titik putus alami.
        sampleArchive(
          planId: 'plan-1',
          title: 'KhatamBersamaKeluargaBesarSepanjangRamadhan',
          startingSurahName: 'Al-Baqarah',
          totalReadingSeconds: 123456,
        ),
        sampleArchive(
          planId: 'plan-2',
          title: 'Khatam Kedua',
          totalReadingSeconds: 0,
        ),
      ];
    registerDependencies(repo);

    await pumpPage(tester, width: 390.0);

    // Tak satu pun RenderFlex meluber: `tester.takeException()` akan berisi
    // `FlutterError` "A RenderFlex overflowed…" bila ada.
    expect(tester.takeException(), isNull);

    // Isi utama tetap terbaca di lebar sempit.
    expect(find.text('Perjalanan yang telah selesai'), findsOneWidget);
    expect(
      find.text('KhatamBersamaKeluargaBesarSepanjangRamadhan'),
      findsOneWidget,
    );
    expect(find.text('Khatam Kedua'), findsOneWidget);
    expect(find.text('Total perjalanan'), findsOneWidget);

    // Judul kepanjangan dipotong dengan elipsis, bukan meluber keluar kartu.
    final titleText = tester.widget<Text>(
      find.text('KhatamBersamaKeluargaBesarSepanjangRamadhan'),
    );
    expect(titleText.overflow, TextOverflow.ellipsis);
    expect(titleText.maxLines, 2);

    // Durasi nol ditulis "—", bukan "0 mnt" yang terbaca seperti data gagal.
    expect(find.text('—'), findsWidgets);

    // Gulir sampai kaki daftar (tombol ekspor ber-gate Pro) juga bersih.
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ekspor seluruh riwayat CSV'), findsOneWidget);
  });

  testWidgets('kartu arsip tetap utuh di lebar ekstra sempit (320 pt)', (
    tester,
  ) async {
    final repo = repoWithTwoArchives();
    registerDependencies(repo);

    await pumpPage(tester, width: 320.0, height: 800.0);

    // Dulu baris "N khatam selesai" pada kartu agregat meluber di 320 pt:
    // labelnya berlebar intrinsik tanpa `Expanded`, sehingga angka besar
    // mendorongnya keluar kartu. Sekarang label memakai `Expanded` + ellipsis
    // dan angkanya `Flexible`+`FittedBox`, jadi lebar sempit pun utuh.
    expect(
      tester.takeException(),
      isNull,
      reason: 'tak boleh ada RenderFlex overflow di 320 pt',
    );

    expect(find.text('Total perjalanan'), findsOneWidget);
    expect(find.text('Halaman'), findsNWidgets(2));
    expect(find.text('Surah awal'), findsNWidgets(2));
    expect(find.text('Khatam Ramadhan'), findsOneWidget);
    expect(find.text('Khatam Keluarga'), findsOneWidget);
  });

  testWidgets('hitungan arsip besar tidak merusak tata letak', (tester) async {
    // Angka "100" jauh lebih lebar dari "2" — inilah kasus yang dulu memotong
    // baris bahkan pada ponsel 390 pt.
    final repo = FakeKhatamRepository()
      ..archives = [
        for (var i = 0; i < 100; i++) sampleArchive(title: 'Khatam ke-$i'),
      ];
    registerDependencies(repo);

    await pumpPage(tester, width: 390.0, height: 900.0);

    expect(tester.takeException(), isNull);
    expect(find.text('Total perjalanan'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('satu arsip → kartu agregat disembunyikan', (tester) async {
    // Kartu ringkasan hanya bermakna bila ada lebih dari satu perjalanan.
    final repo = FakeKhatamRepository()
      ..archives = [sampleArchive(title: 'Khatam Tunggal')];
    registerDependencies(repo);

    await pumpPage(tester);

    expect(find.text('Khatam Tunggal'), findsOneWidget);
    expect(find.text('Total perjalanan'), findsNothing);
    // Judul seksi tetap tampil.
    expect(find.text('Perjalanan yang telah selesai'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('arsip kosong → keadaan kosong, bukan kartu agregat 0', (
    tester,
  ) async {
    registerDependencies(FakeKhatamRepository());

    await pumpPage(tester);

    expect(find.text('Belum ada arsip khatam'), findsOneWidget);
    expect(find.text('Total perjalanan'), findsNothing);
    expect(find.text('Perjalanan yang telah selesai'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('surah awal diambil dari startingSurah, bukan startPosition', (
    tester,
  ) async {
    // `KhatamArchive` membawa dua sumber nama surah: `startPosition.surahNameId`
    // dan `startingSurah.name`. Slot "Surah awal" harus memakai yang kedua —
    // kalau tertukar, layar akan menampilkan surah yang salah.
    final repo = FakeKhatamRepository()
      ..archives = [
        KhatamArchive(
          planId: 'plan-1',
          title: 'Khatam An-Nisa',
          startPosition: sampleStartPosition, // "Al-Fatihah"
          startSource: 'manual',
          startDate: DateTime(2026, 9, 6),
          completedAt: DateTime.utc(2026, 10, 6),
          totalDays: 30,
          totalReading: ReadingDuration(
            seconds: 45000,
            minutes: 750,
            hours: 12.5,
          ),
          pagesRead: 604,
          startingSurah: const KhatamStartingSurah(number: 4, name: 'An-Nisa'),
          adjustmentCount: null,
        ),
      ];
    registerDependencies(repo);

    await pumpPage(tester);

    expect(find.text('An-Nisa'), findsOneWidget);
    expect(find.text('Al-Fatihah'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
