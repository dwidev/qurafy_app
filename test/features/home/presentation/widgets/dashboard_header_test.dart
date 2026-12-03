import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_header.dart';
import 'package:qurafy_app/features/home/presentation/widgets/prayer_time_model.dart';

void main() {
  setUp(() {
    DashboardHeader.resetAlertState();
  });

  Widget buildSubject({
    PrayerType activeTime = PrayerType.dzuhur,
    String? locationName = 'Jakarta, ID',
    String? previewInfo,
    int unreadCount = 0,
    String? collapsedGreeting,
    double collapsedGreetingOpacity = 0.0,
    ThemeData? theme,
  }) {
    return MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: theme ?? QurafyTheme.light,
      home: Scaffold(
        body: DashboardHeader(
          activeTime: activeTime,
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

  testWidgets(
    'menampilkan lencana jumlah saat unreadCount > 0 dengan warna danger',
    (tester) async {
      await tester.pumpWidget(buildSubject(unreadCount: 5));

      final countText = find.text('5');
      expect(countText, findsOneWidget);

      final badgeContainer = tester.widget<Container>(
        find.ancestor(of: countText, matching: find.byType(Container)).first,
      );
      final decoration = badgeContainer.decoration as BoxDecoration;
      expect(decoration.color, QurafyColors.light.danger);
    },
  );

  testWidgets(
    'memicu getaran haptic saat pertama kali unreadCount > 0, tapi tidak berulang saat rebuild/scroll',
    (tester) async {
      final log = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            log.add(call);
            return null;
          });

      // Pertama kali dimuat dengan data unread
      await tester.pumpWidget(buildSubject(unreadCount: 3));
      await tester.pump();
      expect(
        log.where((c) => c.method == 'HapticFeedback.vibrate'),
        hasLength(1),
      );

      // Rebuild kedua (seperti yang terjadi berkali-kali saat user scroll)
      await tester.pumpWidget(buildSubject(unreadCount: 3));
      await tester.pump();

      // Tetap hanya 1 kali, tidak bergetar berulang saat scroll
      expect(
        log.where((c) => c.method == 'HapticFeedback.vibrate'),
        hasLength(1),
      );
    },
  );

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
    expect(find.byIcon(LucideIcons.compass), findsOneWidget);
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

  group('warna teks header mengikuti mode tema', () {
    Color locationColor(WidgetTester tester) =>
        tester.widget<Text>(find.text('Jakarta, ID')).style!.color!;

    testWidgets('mode terang → teks lokasi & countdown gelap', (tester) async {
      await tester.pumpWidget(
        buildSubject(
          theme: QurafyTheme.light,
          previewInfo: '28m lagi menuju Dzuhur',
        ),
      );

      expect(locationColor(tester), QurafyColors.light.body);
      final preview = tester
          .widget<Text>(find.text('28m lagi menuju Dzuhur'))
          .style!
          .color!;
      expect(preview.computeLuminance(), lessThan(0.5));
    });

    testWidgets('mode gelap → teks lokasi & countdown cerah/putih', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          theme: QurafyTheme.dark,
          previewInfo: '28m lagi menuju Dzuhur',
        ),
      );

      // Mode gelap: teks header putih supaya terbaca di atas gradient.
      expect(locationColor(tester), Colors.white);
      final preview = tester
          .widget<Text>(find.text('28m lagi menuju Dzuhur'))
          .style!
          .color!;
      expect(preview.computeLuminance(), greaterThan(0.7));
    });
  });
}
