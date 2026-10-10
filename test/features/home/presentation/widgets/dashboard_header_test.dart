import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_header.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_time_model.dart';

void main() {
  Widget buildSubject({
    PrayerType activeTime = PrayerType.dzuhur,
    bool isDarkBg = false,
    String? locationName = 'Jakarta, ID',
    String? previewInfo,
    int unreadCount = 0,
    String? collapsedGreeting,
    double collapsedGreetingOpacity = 0.0,
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: DashboardHeader(
          activeTime: activeTime,
          isDarkBg: isDarkBg,
          locationName: locationName,
          previewInfo: previewInfo,
          unreadCount: unreadCount,
          collapsedGreeting: collapsedGreeting,
          collapsedGreetingOpacity: collapsedGreetingOpacity,
        ),
      ),
    );
  }

  testWidgets('menampilkan icon notifikasi dengan ukuran besar (20px)', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final bellFinder = find.byIcon(LucideIcons.bell);
    expect(bellFinder, findsOneWidget);

    final iconWidget = tester.widget<Icon>(bellFinder);
    expect(iconWidget.size, 20.0);
  });

  testWidgets(
    'container tombol notifikasi berukuran 38x38 untuk tap area nyaman',
    (tester) async {
      await tester.pumpWidget(buildSubject());

      final containerFinder = find.ancestor(
        of: find.byIcon(LucideIcons.bell),
        matching: find.byType(Container),
      );
      expect(containerFinder, findsWidgets);

      // Verifikasi container terdekat memiliki ukuran 38x38
      final containerSize = tester.getSize(containerFinder.first);
      expect(containerSize.width, 38.0);
      expect(containerSize.height, 38.0);
    },
  );

  testWidgets('menampilkan lencana jumlah saat unreadCount > 0', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(unreadCount: 5));

    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('tidak menampilkan lencana ketika unreadCount = 0', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(unreadCount: 0));

    expect(find.text('0'), findsNothing);
  });

  testWidgets('menampilkan lokasi dan label pill sholat aktif', (tester) async {
    await tester.pumpWidget(
      buildSubject(locationName: 'Bandung, ID', activeTime: PrayerType.dzuhur),
    );

    expect(find.text('Bandung, ID'), findsOneWidget);
    expect(find.textContaining('Dzuhur'), findsOneWidget);
    expect(find.byIcon(LucideIcons.mapPin), findsOneWidget);
  });

  testWidgets(
    'menampilkan sapaan di bawah lokasi saat collapsedGreeting aktif dan opacity > 0',
    (tester) async {
      await tester.pumpWidget(
        buildSubject(
          locationName: 'Jakarta, ID',
          collapsedGreeting: 'Assalamu\'alaikum, Ahmad',
          collapsedGreetingOpacity: 1.0,
        ),
      );

      expect(find.text('Jakarta, ID'), findsOneWidget);
      expect(find.text('Assalamu\'alaikum, Ahmad'), findsOneWidget);
    },
  );

  testWidgets(
    'tidak menampilkan sapaan mini saat collapsedGreetingOpacity = 0',
    (tester) async {
      await tester.pumpWidget(
        buildSubject(
          locationName: 'Jakarta, ID',
          collapsedGreeting: 'Assalamu\'alaikum, Ahmad',
          collapsedGreetingOpacity: 0.0,
        ),
      );

      expect(find.text('Assalamu\'alaikum, Ahmad'), findsNothing);
    },
  );
}
