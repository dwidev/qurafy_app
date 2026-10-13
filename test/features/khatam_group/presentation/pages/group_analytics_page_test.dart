import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_analytics_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/analytics/group_analytics_bloc.dart';
import 'package:qurafy_app/features/khatam_group/presentation/pages/group_analytics_page.dart';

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
            KhatamProgressPoint(
              date: DateTime(2026, 9, 1 + i),
              percent: i * 5,
            ),
        ],
        slots: const KhatamSlotBreakdown(
          done: 0,
          running: 0,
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
      MaterialApp(
        theme: QurafyTheme.light,
        home: GroupAnalyticsPage(
          groupId: 'grp-1',
          groupName: groupName,
          mode: mode,
          memberCount: memberCount,
          viewerIsHost: viewerIsHost,
        ),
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
}
