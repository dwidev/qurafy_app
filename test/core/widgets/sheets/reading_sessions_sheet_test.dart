import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/core/widgets/sheets/reading_sessions_sheet.dart';

void main() {
  final items = [
    const ReadingSessionItem(
      sessionNumber: 1,
      timeRange: '08:00 – 08:10',
      durationMinutes: 10,
      startPositionText: 'Hal 3 (Al-Baqarah: 21)',
      endPositionText: 'Hal 4 (Al-Baqarah: 33)',
    ),
    const ReadingSessionItem(
      sessionNumber: 2,
      timeRange: '08:12 – 08:15',
      durationMinutes: 3,
      startPositionText: 'Hal 4 (Al-Baqarah: 34)',
      endPositionText: 'Hal 5 (Al-Baqarah: 40)',
    ),
  ];

  final subject = const ReadingSessionSubject(
    dayNumber: 2,
    title: 'Al-Baqarah 21 – 40',
  );

  Widget harness(Widget child) => MaterialApp(
    locale: const Locale('id'),

    supportedLocales: AppLocalizations.supportedLocales,

    localizationsDelegates: AppLocalizations.localizationsDelegates,
    debugShowCheckedModeBanner: false,
    theme: QurafyTheme.light,
    home: Scaffold(backgroundColor: const Color(0xFFF5F4F0), body: child),
  );

  testWidgets('menampilkan ringkasan, badge, dan daftar sesi', (tester) async {
    tester.view.physicalSize = const Size(1206, 2200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      harness(
        ReadingSessionsSheet(
          subject: subject,
          summary: const ReadingSessionSummary(
            sessionCount: 2,
            totalDurationMinutes: 13,
            lastReadPositionText: 'Hal 4 (Al-Baqarah: 33)',
          ),
          sessions: items,
          onAction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Sesi Membaca'), findsOneWidget);
    expect(find.text('2 Sesi'), findsOneWidget);
    expect(find.text('13 Menit'), findsOneWidget);
    expect(find.text('Hal 4 (Al-Baqarah: 33)'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    expect(find.text('Lanjutkan Membaca'), findsOneWidget);
  });

  testWidgets('ringkasan tetap tampil saat daftar gagal dimuat', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        ReadingSessionsSheet(
          subject: subject,
          summary: const ReadingSessionSummary(
            sessionCount: 2,
            totalDurationMinutes: 13,
          ),
          isFailed: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Ringkasan dari kartu tidak ikut hilang, dan pesan galat dibedakan dari
    // "belum ada sesi".
    expect(find.text('2 Sesi'), findsOneWidget);
    expect(find.text('13 Menit'), findsOneWidget);
    expect(
      find.text('Riwayat sesi belum bisa dimuat. Coba lagi nanti.'),
      findsOneWidget,
    );
  });

  testWidgets('menampilkan skeleton saat memuat', (tester) async {
    await tester.pumpWidget(
      harness(
        ReadingSessionsSheet(
          subject: subject,
          summary: const ReadingSessionSummary(
            sessionCount: 0,
            totalDurationMinutes: 0,
          ),
          isLoading: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(QfSkeleton), findsWidgets);
    // Badge disembunyikan saat tidak ada sesi — bukan "0 Sesi".
    expect(find.text('0 Sesi'), findsNothing);
  });
}
