import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/home/presentation/widgets/home_dashboard_body.dart';
import 'package:qurafy_app/features/home/presentation/widgets/khatam_group_progress_card.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';

/// Inti permintaan redesign: dashboard harus benar untuk **empat** kondisi, dan
/// yang paling penting — pengguna benar-benar baru tidak boleh melihat statistik
/// maupun kartu ayat. Tes ini mengunci perilaku itu di tingkat komposisi, terpisah
/// dari blok dan jaringan.
void main() {
  // Penanda sederhana untuk tiap bagian, agar tes fokus ke ada/tidaknya bagian,
  // bukan ke isi setiap widget.
  const empty = Key('empty');
  const shortcut = Key('shortcut');
  const menu = Key('menu');
  const plan = Key('plan');
  const groupCard = Key('group');
  const invite = Key('invite');
  const stats = Key('stats');
  const inspiration = Key('inspiration');

  Future<void> pumpBody(
    WidgetTester tester, {
    required bool hasPlan,
    required bool hasGroup,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(
          body: HomeDashboardBody(
            hasPlan: hasPlan,
            hasGroup: hasGroup,
            emptyState: const SizedBox(key: empty),
            shortcutSection: const SizedBox(key: shortcut),
            menuSection: const SizedBox(key: menu),
            planSection: const SizedBox(key: plan),
            groupInvite: const SizedBox(key: invite),
            groupCard: const SizedBox(key: groupCard),
            statsSection: const SizedBox(key: stats),
            inspiration: const SizedBox(key: inspiration),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('HomeDashboardBody — empat kondisi', () {
    testWidgets('A. tanpa plan & tanpa grup: hanya empty state', (
      tester,
    ) async {
      await pumpBody(tester, hasPlan: false, hasGroup: false);

      expect(find.byKey(empty), findsOneWidget);
      expect(find.byKey(plan), findsNothing);
      expect(find.byKey(groupCard), findsNothing);
      // Yang diminta eksplisit: statistik & ayat disembunyikan.
      expect(find.byKey(stats), findsNothing);
      expect(find.byKey(invite), findsNothing);
      // Menu pintasan ikut hilang bersama dashboard kosong.
      expect(find.byKey(menu), findsNothing);
      expect(find.byKey(shortcut), findsNothing);
    });

    testWidgets('B. plan saja: plan + kartu grup, tanpa ajakan plan', (
      tester,
    ) async {
      await pumpBody(tester, hasPlan: true, hasGroup: false);

      expect(find.byKey(plan), findsOneWidget);
      expect(find.byKey(groupCard), findsOneWidget);
      expect(find.byKey(stats), findsOneWidget);
      expect(find.byKey(empty), findsNothing);
      expect(find.byKey(invite), findsNothing);
      expect(find.byKey(menu), findsOneWidget);

      // Menu pintasan duduk paling atas: di atas kartu Jadwal/Habit.
      final menuY = tester.getTopLeft(find.byKey(menu)).dy;
      final shortcutY = tester.getTopLeft(find.byKey(shortcut)).dy;
      final planY = tester.getTopLeft(find.byKey(plan)).dy;
      expect(shortcutY, greaterThan(menuY));
      expect(planY, greaterThan(shortcutY));
    });

    testWidgets('C. grup saja: ajakan plan + grup (sekali) + statistik', (
      tester,
    ) async {
      await pumpBody(tester, hasPlan: false, hasGroup: true);

      expect(find.byKey(invite), findsOneWidget);
      // Kartu grup tepat sekali — bukan dua (pernah terjadi: kartu analitik
      // ikut menampilkan grup, jadi grup muncul dobel).
      expect(find.byKey(groupCard), findsOneWidget);
      // Grup juga memunculkan statistik & kutipan ayat sekarang.
      expect(find.byKey(stats), findsOneWidget);
      expect(find.byKey(plan), findsNothing);
      expect(find.byKey(empty), findsNothing);
    });

    testWidgets('D. plan & grup: semuanya tampil', (tester) async {
      await pumpBody(tester, hasPlan: true, hasGroup: true);

      expect(find.byKey(plan), findsOneWidget);
      expect(find.byKey(groupCard), findsOneWidget);
      expect(find.byKey(stats), findsOneWidget);
      expect(find.byKey(inspiration), findsOneWidget);
      expect(find.byKey(invite), findsNothing);
      expect(find.byKey(empty), findsNothing);
    });

    testWidgets('kartu tampil berurutan tanpa label judul seksi kaku', (
      tester,
    ) async {
      await pumpBody(tester, hasPlan: true, hasGroup: true);

      // Label teks seksi tidak dimunculkan agar dashboard tenang dan bersih.
      expect(find.text('Hari Ini'), findsNothing);
      expect(find.text('Khatam Bareng'), findsNothing);
      expect(find.text('Statistik'), findsNothing);
      expect(find.text('Inspirasi'), findsNothing);

      // Urutannya: plan -> statistik -> grup -> inspirasi.
      final planY = tester.getTopLeft(find.byKey(plan)).dy;
      final statsY = tester.getTopLeft(find.byKey(stats)).dy;
      final groupY = tester.getTopLeft(find.byKey(groupCard)).dy;
      final inspirationY = tester.getTopLeft(find.byKey(inspiration)).dy;
      expect(statsY, greaterThan(planY));
      expect(groupY, greaterThan(statsY));
      expect(inspirationY, greaterThan(groupY));
    });

    testWidgets('fresh user: tak ada label kelompok sama sekali', (
      tester,
    ) async {
      await pumpBody(tester, hasPlan: false, hasGroup: false);

      expect(find.text('Hari Ini'), findsNothing);
      expect(find.text('Khatam Bareng'), findsNothing);
      expect(find.text('Statistik'), findsNothing);
      expect(find.text('Inspirasi'), findsNothing);
    });

    testWidgets('grup saja: nama grup muncul tepat SEKALI di dashboard', (
      tester,
    ) async {
      // Susunan nyata seperti `home_page`: satu kartu grup + seksi statistik
      // yang **tidak** memuat kartu grup lain. Pernah terjadi nama grup tampil
      // dua kali (kartu progress + kartu analitik), dan itu membingungkan.
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: QurafyTheme.light,
          home: Scaffold(
            body: HomeDashboardBody(
              hasPlan: false,
              hasGroup: true,
              groupInvite: const SizedBox(key: invite),
              groupCard: KhatamGroupProgressCard(
                group: KhatamGroup(
                  id: 'g1',
                  name: 'Khatam Keluarga',
                  mode: KhatamGroupMode.estafet,
                  targetDate: DateTime(2099, 12, 31),
                  memberCount: 6,
                  collectiveProgressPercent: 42,
                ),
              ),
              statsSection: const Column(children: [SizedBox(key: stats)]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khatam Keluarga'), findsOneWidget);
    });
  });
}
