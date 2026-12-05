import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/khatam/domain/entities/schedule_filter.dart';
import 'package:qurafy_app/features/khatam/presentation/widgets/plan_timeline_header.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

void main() {
  Widget buildHeader({
    required String activeFilter,
    String activeFilterLabel = 'Semua',
    VoidCallback? onClearFilter,
    Widget? filterAction,
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: PlanTimelineHeader(
          activeFilter: activeFilter,
          activeFilterLabel: activeFilterLabel,
          onClearFilter: onClearFilter ?? () {},
          filterAction: filterAction,
        ),
      ),
    );
  }

  group('PlanTimelineHeader', () {
    testWidgets('menampilkan chip "Hari ini" saat filter hari ini aktif', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHeader(
          activeFilter: ScheduleFilter.today,
          activeFilterLabel: 'Hari ini',
        ),
      );

      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
    });

    testWidgets('tombol tutup pada chip memicu onClearFilter', (tester) async {
      var cleared = false;
      await tester.pumpWidget(
        buildHeader(
          activeFilter: ScheduleFilter.today,
          activeFilterLabel: 'Hari ini',
          onClearFilter: () => cleared = true,
        ),
      );

      // Tombol tutup dirender sebagai ikon LucideIcons.x di dalam chip.
      final closeButton = find.byIcon(LucideIcons.x);
      expect(closeButton, findsOneWidget);

      await tester.tap(closeButton);
      await tester.pump();

      expect(cleared, isTrue);
    });

    testWidgets('tanpa chip saat filter "Semua Jadwal"', (tester) async {
      await tester.pumpWidget(buildHeader(activeFilter: ScheduleFilter.all));

      expect(find.text('Hari ini'), findsNothing);
      expect(find.text('Semua'), findsNothing);
    });
  });
}
