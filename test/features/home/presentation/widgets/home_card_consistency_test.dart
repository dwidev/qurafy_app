import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';
import 'package:qurafy_app/features/home/presentation/widgets/home_analytics_tile.dart';
import 'package:qurafy_app/features/home/presentation/widgets/home_card.dart';
import 'package:qurafy_app/features/home/presentation/widgets/khatam_group_progress_card.dart';
import 'package:qurafy_app/features/home/presentation/widgets/inspiration_card.dart';
import 'package:qurafy_app/features/home/presentation/widgets/personal_plan_invite_card.dart';
import 'package:qurafy_app/features/home/presentation/widgets/quick_reading_card.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';

/// Dashboard Home punya satu bahasa visual: [HomeCard]. Setiap kartu wajib
/// memakainya, kalau tidak gaya akan menyimpang lagi (dulu tiap kartu menyetel
/// radius/bayangan/padding sendiri, dan hasilnya terasa tidak konsisten).
void main() {
  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: QurafyTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('HomeAnalyticsTile memakai HomeCard', (tester) async {
    await pump(tester, const HomeAnalyticsTile());
    expect(find.byType(HomeCard), findsOneWidget);
    expect(find.byType(QfProBadge), findsNothing);
  });

  testWidgets(
    'HomeAnalyticsTile menampilkan badge PRO saat showProBadge true',
    (tester) async {
      await pump(tester, const HomeAnalyticsTile(showProBadge: true));
      expect(find.byType(QfProBadge), findsOneWidget);
    },
  );

  testWidgets('InspirationCard adalah banner bertaut, bukan kartu teks', (
    tester,
  ) async {
    var tapped = false;
    await pump(tester, InspirationCard(onTap: () => tapped = true));

    // Banner sengaja tidak memakai HomeCard: latarnya foto, bukan permukaan.
    expect(find.byType(HomeCard), findsNothing);
    expect(find.byType(InkWell), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    expect(tapped, isTrue);
  });

  testWidgets('PersonalPlanInviteCard memakai HomeCard', (tester) async {
    await pump(tester, const PersonalPlanInviteCard());
    expect(find.byType(HomeCard), findsOneWidget);
  });

  testWidgets('KhatamGroupProgressCard memakai HomeCard saat terisi', (
    tester,
  ) async {
    await pump(
      tester,
      KhatamGroupProgressCard(
        group: KhatamGroup(
          id: 'g1',
          name: 'Khatam Keluarga',
          mode: KhatamGroupMode.estafet,
          targetDate: DateTime(2099, 12, 31),
          memberCount: 6,
          collectiveProgressPercent: 42,
        ),
      ),
    );
    expect(find.byType(HomeCard), findsOneWidget);
  });

  testWidgets('KhatamGroupProgressCard memakai HomeCard saat kosong', (
    tester,
  ) async {
    await pump(tester, const KhatamGroupProgressCard());
    expect(find.byType(HomeCard), findsOneWidget);
  });

  testWidgets('QuickReadingCard memakai HomeCard', (tester) async {
    await pump(tester, const QuickReadingCard());
    expect(find.byType(HomeCard), findsOneWidget);
  });

  // ── Regresi: kartu Statistik harus tetap terbaca di dark mode ─────────────
  // Dulu gradasinya di-hardcode sehingga di dark mode kartu tenggelam ke latar
  // (#171717). Sekarang gradasi & border ikut menyesuaikan brightness.
  group('HomeAnalyticsTile di dark mode', () {
    Future<BoxDecoration> pumpAndReadDecoration(
      WidgetTester tester,
      Brightness brightness,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: brightness == Brightness.dark
              ? QurafyTheme.dark
              : QurafyTheme.light,
          home: const Scaffold(body: HomeAnalyticsTile(showProBadge: true)),
        ),
      );
      await tester.pumpAndSettle();

      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(HomeCard),
              matching: find.byType(Container),
            )
            .first,
      );
      return container.decoration! as BoxDecoration;
    }

    testWidgets('tidak error dan gradasinya berbeda dari light mode', (
      tester,
    ) async {
      final dark = await pumpAndReadDecoration(tester, Brightness.dark);
      final light = await pumpAndReadDecoration(tester, Brightness.light);

      expect(tester.takeException(), isNull);
      expect(dark.gradient, isNotNull);
      expect(light.gradient, isNotNull);
      expect(dark.gradient!.colors, isNot(equals(light.gradient!.colors)));
    });

    testWidgets('badge PRO tetap tampil di dark mode', (tester) async {
      await pumpAndReadDecoration(tester, Brightness.dark);
      expect(find.byType(QfProBadge), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // ── QfProBadge: cegah kombinasi color + gradient yang bikin BoxDecoration
  // throw saat runtime.
  test('QfProBadge menolak backgroundColor dan gradient sekaligus', () {
    expect(
      () => QfProBadge(
        backgroundColor: const Color(0xFF000000),
        gradient: const LinearGradient(
          colors: [Color(0xFF22C55E), Color(0xFF15803D)],
        ),
      ),
      throwsAssertionError,
    );
  });
}
