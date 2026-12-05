import '../../../../support/localized_test_app.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/analytics/domain/entities/analytics_duration.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/weekly_activity_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_analytics_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/analytics/group_analytics_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/detail/group_analytics_page.dart';

import '../bloc/fakes/fake_khatam_group_repository.dart';

void main() {
  final sl = GetIt.I;

  tearDown(() async {
    await sl.reset();
  });

  /// Daftarkan **hanya** [GroupAnalyticsBloc]. Sengaja tanpa `GroupDetailBloc`:
  /// layar ini tak boleh menuntutnya lagi — identitas grup datang dari rute.
  void registerAnalytics(FakeKhatamGroupRepository repo) {
    sl.registerFactory<GroupAnalyticsBloc>(
      () => GroupAnalyticsBloc(
        'grp-1',
        GetGroupAnalyticsUseCase(repo),
        WatchGroupSessionCreatedUseCase(repo),
      ),
    );
  }

  /// Analitik minimal dengan [dayCount] titik progres (jadi chip "N hari" ada).
  KhatamGroupAnalytics analyticsWith({required int dayCount}) =>
      KhatamGroupAnalytics(
        progress: [
          for (var i = 0; i < dayCount; i++)
            KhatamProgressPoint(date: DateTime(2026, 9, 1 + i), percent: i * 5),
        ],
        slots: const KhatamSlotBreakdown(
          done: 0,
          taken: 0,
          scheduled: 0,
          missed: 0,
          open: 0,
        ),
        contributions: const [],
        memberDetails: const [],
        currentStreak: 0,
        longestStreak: 0,
        averagePortionsPerDay: 0,
        rangeStart: DateTime(2026, 9, 1),
        rangeEnd: DateTime(2026, 9, 14),
      );

  Future<void> pump(
    WidgetTester tester, {
    String? groupName,
    String? mode,
    int? memberCount,
    bool viewerIsHost = false,
  }) async {
    await tester.pumpWidget(
      localizedTestApp(
        GroupAnalyticsPage(
          groupId: 'grp-1',
          groupName: groupName,
          mode: mode,
          memberCount: memberCount,
          viewerIsHost: viewerIsHost,
        ),
        theme: QurafyTheme.light,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('identitas dari rute tampil — tanpa GroupDetailBloc', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWith(dayCount: 7);
    registerAnalytics(repo);

    await pump(
      tester,
      groupName: 'Khatam Keluarga',
      mode: 'estafet',
      memberCount: 4,
    );

    expect(find.text('Khatam Keluarga'), findsOneWidget);
    expect(find.text('Estafet'), findsOneWidget);
    expect(find.text('4 anggota'), findsOneWidget);
    // Tak ada Detail yang dimuat hanya demi kepala halaman.
    expect(repo.getDetailCalls, 0);
  });

  testWidgets('jumlah anggota tak diturunkan dari memberDetails (non-host)', (
    tester,
  ) async {
    // Payload analitik **tak** membawa jumlah anggota; kalau layar mencoba
    // menurunkannya dari `memberDetails`, chip-nya salah/absen. Di sini
    // memberDetails kosong tapi jumlah dari rute tetap tampil.
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWith(dayCount: 3);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'bersama', memberCount: 9);

    expect(find.text('9 anggota'), findsOneWidget);
    expect(repo.getDetailCalls, 0);
  });

  testWidgets('tanpa jumlah anggota dari rute → chip anggota disembunyikan', (
    tester,
  ) async {
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWith(dayCount: 2);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    expect(find.textContaining('anggota'), findsNothing);
    expect(repo.getDetailCalls, 0);
  });

  /// Bacaan bertanggal untuk satu anggota — supaya seri harian ada isinya.
  List<KhatamReadingDetail> sampleReadings() => [
    KhatamReadingDetail(
      id: 'r-1',
      verseRange: 'Al-Baqarah 1 – 10',
      status: KhatamReadingStatus.done,
      date: DateTime(2026, 9, 1),
    ),
    KhatamReadingDetail(
      id: 'r-2',
      verseRange: 'Al-Baqarah 11 – 20',
      status: KhatamReadingStatus.taken,
      date: DateTime(2026, 9, 2),
    ),
  ];

  /// Grup yang **sudah jauh maju** (puncak ≥ 81%) → skala penuh 0–100%,
  /// sehingga garis harian & garis target ikut tampil.
  KhatamGroupAnalytics analyticsFullScale() => KhatamGroupAnalytics(
    progress: [
      KhatamProgressPoint(date: DateTime(2026, 9, 1), percent: 55),
      KhatamProgressPoint(date: DateTime(2026, 9, 2), percent: 70),
      KhatamProgressPoint(date: DateTime(2026, 9, 3), percent: 92),
    ],
    slots: const KhatamSlotBreakdown(
      done: 0,
      taken: 0,
      scheduled: 0,
      missed: 0,
      open: 0,
    ),
    contributions: const [],
    memberDetails: [
      KhatamMemberDetail(
        member: const KhatamGroupMember(
          id: 'm-1',
          name: 'Ahmad',
          isHost: true,
          hasConsent: true,
        ),
        readings: sampleReadings(),
        portionsDone: 1,
        portionsTaken: 2,
        versesRead: 10,
      ),
    ],
    currentStreak: 0,
    longestStreak: 0,
    averagePortionsPerDay: 0,
    rangeStart: DateTime(2026, 9, 1),
    rangeEnd: DateTime(2026, 9, 3),
    // 45 menit baca kolektif (2.700 detik) — mengisi stat "menit dibaca
    // bersama" di panel ringkasan. Menit diambil dari `total.minutes` server.
    prayerDistribution: const KhatamPrayerDistribution(
      total: AnalyticsDuration(seconds: 2700, minutes: 45, hours: 0.8),
    ),
  );

  /// Grup yang **baru mulai** (puncak 6%, hanya ~4 hari) — persis seperti
  /// keluhan "batangnya tak naik" pada grup yang baru dibuat.
  KhatamGroupAnalytics analyticsFreshGroup() => KhatamGroupAnalytics(
    progress: [
      KhatamProgressPoint(date: DateTime(2026, 10, 10), percent: 1),
      KhatamProgressPoint(date: DateTime(2026, 10, 11), percent: 3),
      KhatamProgressPoint(date: DateTime(2026, 10, 12), percent: 5),
      KhatamProgressPoint(date: DateTime(2026, 10, 13), percent: 6),
    ],
    slots: const KhatamSlotBreakdown(
      done: 0,
      taken: 0,
      scheduled: 0,
      missed: 0,
      open: 0,
    ),
    contributions: const [],
    memberDetails: [
      KhatamMemberDetail(
        member: const KhatamGroupMember(
          id: 'm-1',
          name: 'Ahmad',
          isHost: true,
          hasConsent: true,
        ),
        readings: [
          KhatamReadingDetail(
            id: 'r-1',
            verseRange: 'Al-Baqarah 1 – 10',
            status: KhatamReadingStatus.done,
            date: DateTime(2026, 10, 10),
          ),
        ],
        portionsDone: 1,
        portionsTaken: 1,
        versesRead: 10,
      ),
    ],
    currentStreak: 0,
    longestStreak: 0,
    averagePortionsPerDay: 0,
    rangeStart: DateTime(2026, 10, 10),
    rangeEnd: DateTime(2026, 10, 13),
  );

  testWidgets(
    'skala penuh (grup maju) → sumbu 100%, garis harian & target tampil',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 12000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeKhatamGroupRepository()
        ..analytics = analyticsFullScale();
      registerAnalytics(repo);

      await pump(tester, groupName: 'Khatam A', mode: 'estafet');

      expect(find.text('Kemajuan kelompok'), findsNWidgets(2));
      expect(find.text('Grup sudah menuntaskan 92%'), findsOneWidget);

      // Skala penuh → label sumbu 100%/50%.
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      // Garis harian tampil pada skala penuh.
      expect(find.text('Kemajuan kumulatif'), findsOneWidget);
      expect(find.text('Bacaan tuntas tiap hari'), findsOneWidget);
    },
  );

  testWidgets(
    'grup baru (puncak 6%) → sumbu di-zoom ke 20% agar batang terlihat naik',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 12000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeKhatamGroupRepository()
        ..analytics = analyticsFreshGroup();
      registerAnalytics(repo);

      await pump(tester, groupName: 'Khatam A', mode: 'estafet');

      expect(find.text('Grup sudah menuntaskan 6%'), findsOneWidget);

      // Sumbu atas menyebut 20% (skala ter-zoom), bukan 100%.
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('10%'), findsOneWidget);
      expect(find.text('100%'), findsNothing);

      // Garis harian disembunyikan di grup baru — ia terbaca seolah menurun.
      expect(find.text('Kemajuan kumulatif'), findsOneWidget);
      expect(find.text('Bacaan tuntas tiap hari'), findsNothing);
    },
  );

  testWidgets('tanpa bacaan → seri harian disembunyikan (tak ada legenda)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Skala penuh (puncak 92%) TAPI memberDetails tanpa bacaan → seri harian
    // benar-benar tak punya data, jadi tak boleh dikarang.
    final base = analyticsFullScale();
    final repo = FakeKhatamGroupRepository()
      ..analytics = KhatamGroupAnalytics(
        progress: base.progress,
        slots: base.slots,
        contributions: base.contributions,
        memberDetails: const [],
        currentStreak: 0,
        longestStreak: 0,
        averagePortionsPerDay: 0,
        rangeStart: base.rangeStart,
        rangeEnd: base.rangeEnd,
      );
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Batang kumulatif tetap ada, tapi tak ada garis harian yang dikarang.
    expect(find.text('Kemajuan kumulatif'), findsOneWidget);
    expect(find.text('Bacaan tuntas tiap hari'), findsNothing);
  });

  testWidgets('legend dua seri tak meluber di layar sempit (360 px)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 12000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository()..analytics = analyticsFullScale();
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Wrap membuat legend mengalir ke baris berikutnya, bukan meluber keluar.
    expect(tester.takeException(), isNull);
    expect(find.text('Kemajuan kumulatif'), findsOneWidget);
    expect(find.text('Bacaan tuntas tiap hari'), findsOneWidget);
  });

  testWidgets('tanpa data progres → ajakan jelas, bukan grafik kosong', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWith(dayCount: 0);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    expect(find.text('Belum ada kemajuan tercatat.'), findsOneWidget);
    expect(
      find.text('Kemajuan grup akan muncul di sini setelah ada bacaan tuntas.'),
      findsOneWidget,
    );
    // Tak ada sumbu/legend yang menyesatkan saat seri kosong.
    expect(find.text('Kemajuan kumulatif'), findsNothing);
  });

  // ── Redesign: ringkasan jelas + anggota digabung + seksi kosong disembunyikan

  testWidgets('ringkasan menyebut cakupan angka (bukan "ayat" ambigu)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository()..analytics = analyticsFullScale();
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    expect(find.text('Ringkasan grup'), findsOneWidget);
    // Label menyebut bahwa angka itu gabungan seluruh anggota.
    expect(find.text('dibaca bersama'), findsOneWidget);
    expect(find.text('Kemajuan kelompok'), findsNWidgets(2));

    // Angka pertama adalah menit baca kolektif (2.700 detik → 45), bukan
    // hitungan ayat yang nilainya tetap 6.236 apa pun yang grup lakukan.
    expect(find.text('45'), findsOneWidget);
    expect(find.text('menit'), findsOneWidget);
    expect(find.text('ayat'), findsNothing);
  });

  testWidgets('anggota digabung: satu kartu memuat porsi & bacaan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Satu anggota muncul di memberDetails DAN contributions.
    final base = analyticsFullScale();
    final repo = FakeKhatamGroupRepository()
      ..analytics = KhatamGroupAnalytics(
        progress: base.progress,
        slots: const KhatamSlotBreakdown(
          done: 3,
          taken: 1,
          scheduled: 0,
          missed: 0,
          open: 0,
        ),
        contributions: [
          KhatamMemberContribution(
            member: const KhatamGroupMember(
              id: 'm-1',
              name: 'Ahmad',
              isHost: true,
              hasConsent: true,
            ),
            portionsDone: 3,
            portionsTaken: 5,
          ),
        ],
        memberDetails: base.memberDetails,
        currentStreak: 0,
        longestStreak: 0,
        averagePortionsPerDay: 0,
        rangeStart: base.rangeStart,
        rangeEnd: base.rangeEnd,
      );
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Satu seksi "Anggota" (bukan dua seksi terpisah yang mengulang).
    expect(find.text('Anggota'), findsOneWidget);
    expect(find.text('Bacaan per anggota'), findsNothing);
    expect(find.text('Ringkasan kontribusi'), findsNothing);
    // Informasi porsi & ayat sama-sama di kartu anggota.
    expect(find.text('3 porsi tuntas · 5 diambil'), findsOneWidget);
    expect(find.textContaining('ayat'), findsWidgets);
  });

  testWidgets('aktivitas mingguan tanpa data → card pesan jujur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWith(dayCount: 4); // weeklyActivity default kosong
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Judul seksi tetap tampil (di luar kartu); kartu hanya membawa pesan
    // jujur, bukan grafik kosong. Pesan ini sekarang satu-satunya sumber:
    // sebelumnya ditulis dua kali (di halaman dan di kartu mingguan).
    expect(find.text('Aktivitas mingguan'), findsOneWidget);
    expect(
      find.text('Belum ada catatan menit membaca pekan lalu.'),
      findsOneWidget,
    );
    // Seksi yang memang ada tetap tampil.
    expect(find.text('Sebaran porsi'), findsOneWidget);
  });

  testWidgets('sebaran porsi menjelaskan maknanya dengan kalimat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeKhatamGroupRepository()
      ..analytics = KhatamGroupAnalytics(
        progress: [KhatamProgressPoint(date: DateTime(2026, 9, 1), percent: 0)],
        slots: const KhatamSlotBreakdown(
          done: 3,
          taken: 1,
          scheduled: 0,
          missed: 0,
          open: 0,
        ),
        contributions: const [],
        memberDetails: const [],
        currentStreak: 0,
        longestStreak: 0,
        averagePortionsPerDay: 0,
        rangeStart: DateTime(2026, 9, 1),
        rangeEnd: DateTime(2026, 9, 1),
      );
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    expect(find.textContaining('75% tuntas'), findsOneWidget);
  });

  testWidgets('aktivitas mingguan: menit grup per hari + total mingguan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    KhatamWeeklyBar bar(
      String day,
      DateTime date,
      int minutes, {
      bool isToday = false,
    }) => KhatamWeeklyBar(
      day: day,
      date: date,
      duration: AnalyticsDuration(
        seconds: minutes * 60,
        minutes: minutes,
        hours: minutes / 60.0,
      ),
      isToday: isToday,
    );

    // Satu pekan dari server, menit grup: 5 + 0 + 20 + 0 + 0 + 0 + 0 = 25.
    final repo = FakeKhatamGroupRepository()
      ..analytics = KhatamGroupAnalytics(
        progress: [
          KhatamProgressPoint(date: DateTime(2026, 9, 1), percent: 10),
        ],
        slots: const KhatamSlotBreakdown(
          done: 5,
          taken: 0,
          scheduled: 0,
          missed: 0,
          open: 0,
        ),
        contributions: const [],
        memberDetails: const [],
        currentStreak: 0,
        longestStreak: 0,
        averagePortionsPerDay: 0,
        rangeStart: DateTime(2026, 8, 31),
        rangeEnd: DateTime(2026, 9, 6),
        weeklyActivity: KhatamWeeklyActivityGroup(
          weekRange: '31 Agu – 6 Sep',
          totalDuration: AnalyticsDuration(
            seconds: 1500,
            minutes: 25,
            hours: 0.4,
          ),
          bars: [
            bar('Sen', DateTime(2026, 8, 31), 5),
            bar('Sel', DateTime(2026, 9, 1), 0),
            bar('Rab', DateTime(2026, 9, 2), 20),
            bar('Kam', DateTime(2026, 9, 3), 0),
            bar('Jum', DateTime(2026, 9, 4), 0),
            bar('Sab', DateTime(2026, 9, 5), 0, isToday: true),
            bar('Min', DateTime(2026, 9, 6), 0),
          ],
        ),
      );
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Judul card (kartu sama dengan personal, versi grup).
    expect(find.text('Aktivitas mingguan'), findsOneWidget);

    // Label rentang pekan dari server tampil di baris judul.
    expect(find.text('31 Agu – 6 Sep'), findsNWidgets(2));

    // Total mingguan = 25 menit, dengan label khasnya.
    expect(find.text('25'), findsWidgets);
    expect(find.text('menit dibaca bersama'), findsOneWidget);

    // Label hari muncul SATU-SATUNYA untuk Senin–Minggu (7 hari), persis
    // kartu personal — bukan semua baris weeklyActivity.
    for (final day in const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']) {
      expect(find.text(day), findsOneWidget);
    }
    expect(find.text('Pribadi'), findsNothing);
    expect(find.text('Grup'), findsNothing);

    // Garis target 20 menit/hari sudah dihapus — kartu grup tak menetapkan
    // target harian, jadi tak ada labelnya.
    expect(find.textContaining('Target 20'), findsNothing);
  });

  // ── Fitur 3: kalender konsistensi dari server + navigasi bulan ─────────

  /// Kalender server minimal: Oktober 2026, 6 hari aktif, total 840 menit.
  /// Analitik dengan kalender server untuk [month]/[year] (default Oktober 2026).
  ///
  /// [monthLabel] dipetakan manual supaya test tak bergantung pada
  /// `DateTime.now()` yang di-patch ke Oktober 2026 oleh setup test.
  KhatamGroupAnalytics analyticsWithServerCalendar({
    int month = 10,
    int year = 2026,
  }) {
    const labels = <int, String>{
      1: 'Januari',
      2: 'Februari',
      3: 'Maret',
      4: 'April',
      5: 'Mei',
      6: 'Juni',
      7: 'Juli',
      8: 'Agustus',
      9: 'September',
      10: 'Oktober',
      11: 'November',
      12: 'Desember',
    };
    final lastDay = DateTime(year, month + 1, 0).day;

    return KhatamGroupAnalytics(
      progress: const [],
      slots: const KhatamSlotBreakdown(
        done: 0,
        taken: 0,
        scheduled: 0,
        missed: 0,
        open: 0,
      ),
      contributions: const [],
      memberDetails: const [],
      currentStreak: 0,
      longestStreak: 0,
      averagePortionsPerDay: 0,
      rangeStart: DateTime(year, month, 1),
      rangeEnd: DateTime(year, month, lastDay),
      calendar: KhatamGroupCalendar(
        month: month,
        year: year,
        monthLabel: '${labels[month]} $year',
        totalDuration: AnalyticsDuration(
          seconds: 50400,
          minutes: 840,
          hours: 14,
        ),
        activeDays: 6,
        days: [
          KhatamCalendarDay(
            date: DateTime(year, month, 1),
            dayNumber: 1,
            status: KhatamCalendarDayStatus.completed,
            duration: AnalyticsDuration(seconds: 1800, minutes: 30, hours: 0.5),
          ),
        ],
      ),
    );
  }

  testWidgets(
    'kalender server → total menit, hari aktif, & label bulan tampil',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 12000);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeKhatamGroupRepository()
        ..analytics = analyticsWithServerCalendar();
      registerAnalytics(repo);

      await pump(tester, groupName: 'Khatam A', mode: 'estafet');

      // Ringkasan total menit & hari aktif dari server. Kini dua statistik
      // berlabel di kaki kartu kalender — sebelumnya satu baris teks lepas
      // "840 menit · 6 hari aktif" di luar kartu.
      expect(find.text('840'), findsOneWidget);
      expect(find.text('menit baca'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('hari aktif'), findsOneWidget);
      // Label bulan dari server tampil (judul kalender + baris navigasi).
      expect(find.text('Oktober 2026'), findsWidgets);
      // Panah navigasi bulan tersedia — kini di dalam kartu kalender.
      expect(find.byTooltip('Bulan sebelumnya'), findsOneWidget);
      expect(find.byTooltip('Bulan berikutnya'), findsOneWidget);
    },
  );

  testWidgets('navigasi bulan → kirim ChangeAnalyticsMonth & muat ulang', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // September 2026 = bulan lampau relatif "sekarang" (Oktober 2026 di test),
    // jadi panah "bulan berikutnya" aktif.
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWithServerCalendar(month: 9);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Ketuk panah berikutnya → bulan berpindah ke Oktober 2026.
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    // Maju melewati debounce (250ms) agar permintaan bulan berikutnya terkirim.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Repository menerima panggilan analitik dengan bulan/tahun berikutnya.
    expect(repo.lastAnalyticsMonth, 10);
    expect(repo.lastAnalyticsYear, 2026);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ganti bulan tidak me-reload seluruh halaman', (tester) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // September 2026 = bulan lampau → panah "bulan berikutnya" aktif.
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWithServerCalendar(month: 9);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    // Halaman penuh sudah tampil (bukan spinner awal).
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Aktifkan gate HANYA untuk permintaan ganti bulan (load awal sudah lewat).
    repo.analyticsGate = Completer<void>();

    // Ketuk panah berikutnya, lalu maju melewati debounce agar permintaan
    // bulan berikutnya terkirim (fetch masih menggantung di analyticsGate).
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pump(
      const Duration(milliseconds: 500),
    ); // debounce (400ms) fires
    await tester.pump(); // frame untuk merender state isCalendarLoading

    // Saat memuat bulan lain, grid tanggal dikosongkan (sel jadi `SizedBox`
    // tanpa angka) lalu `AnimatedSwitcher` memudarkan grid baru masuk.
    // Tidak ada `LinearProgressIndicator` atau `CircularProgressIndicator`.
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Grid saat loading tak menampilkan angka tanggal — dicek lewat
    // `AnimatedSwitcher` yang seharusnya memuat grid kosong.
    expect(find.byType(AnimatedSwitcher), findsWidgets);

    // Isi halaman (judul grup) tetap tampil selama ganti bulan.
    expect(find.text('Khatam A'), findsWidgets);

    // Lepaskan gate → pemuatan selesai, grid tanggal memudar masuk.
    repo.analyticsGate!.complete();
    await tester.pumpAndSettle();

    // `AnimatedSwitcher` masih ada, tapi grid sekarang bertanggal.
    expect(find.byType(AnimatedSwitcher), findsWidgets);
  });

  /// Panah **kiri** harus memicu fade yang sama seperti panah kanan: tanggal
  /// dikosongkan, label bulan bergeser seketika, lalu tanggal memudar masuk.
  testWidgets('panah sebelumnya → fade tanggal + label bergeser', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Oktober 2026 → September 2026 tersedia di kiri.
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWithServerCalendar(month: 10);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    repo.analyticsGate = Completer<void>();
    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    // Label bergeser seketika walau server belum jawab.
    expect(find.text('September'), findsWidgets);
    // Grid dianimasikan lewat AnimatedSwitcher.
    expect(find.byType(AnimatedSwitcher), findsWidgets);

    repo.analyticsGate!.complete();
    await tester.pumpAndSettle();
  });

  /// Sama untuk arah sebaliknya.
  testWidgets('panah berikutnya → fade tanggal + label bergeser', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 12000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Mulai dari September 2026 (bukan bulan berjalan — hari ini Oktober 2026)
    // supaya panah kanan aktif; Oktober adalah batas atas yang tak boleh
    // dilewati.
    final repo = FakeKhatamGroupRepository()
      ..analytics = analyticsWithServerCalendar(month: 9);
    registerAnalytics(repo);

    await pump(tester, groupName: 'Khatam A', mode: 'estafet');

    repo.analyticsGate = Completer<void>();
    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.text('Oktober'), findsWidgets);
    expect(find.byType(AnimatedSwitcher), findsWidgets);

    repo.analyticsGate!.complete();
    await tester.pumpAndSettle();
  });
}
