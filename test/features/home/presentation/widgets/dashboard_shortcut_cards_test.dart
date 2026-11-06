import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/home/presentation/widgets/dashboard_shortcut_cards.dart';

void main() {
  Widget buildApp(Widget child) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(padding: const EdgeInsets.all(16.0), child: child),
        ),
      ),
    );
  }

  const sampleHabits = [
    DashboardHabitItem(
      title: 'Sholat Subuh',
      icon: LucideIcons.sunrise,
      done: true,
    ),
    DashboardHabitItem(
      title: 'Tilawah Al-Qur\'an',
      icon: LucideIcons.bookOpen,
      done: false,
    ),
    DashboardHabitItem(
      title: 'Dzikir pagi',
      icon: LucideIcons.heart,
      done: false,
    ),
  ];

  testWidgets(
    'tekan lama kartu Habit memunculkan aksi cepat dan memungkinkan checklist',
    (tester) async {
      await tester.pumpWidget(
        buildApp(
          DashboardShortcutCards(
            date: DateTime(2026, 10, 27),
            habits: sampleHabits,
            onCalendarTap: () {},
            onHabitTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Habit'), findsOneWidget);
      expect(find.text('Aksi Cepat Habit'), findsNothing);

      await tester.longPress(find.text('Habit'));
      await tester.pumpAndSettle();

      expect(find.text('Aksi Cepat Habit'), findsOneWidget);
      expect(find.text('1 dari 3 selesai (33%)'), findsOneWidget);

      final tilawahTile = find.ancestor(
        of: find.text('Tilawah Al-Qur\'an'),
        matching: find.byType(InkWell),
      );
      await tester.tap(tilawahTile.last);
      await tester.pumpAndSettle();

      expect(find.text('2 dari 3 selesai (67%)'), findsOneWidget);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      expect(find.text('Aksi Cepat Habit'), findsNothing);
      expect(find.text('67% hari ini'), findsOneWidget);
    },
  );

  testWidgets('persentase kartu memakai seluruh habit, bukan hanya preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildApp(
        DashboardShortcutCards(
          date: DateTime(2026, 10, 27),
          habits: const [
            DashboardHabitItem(
              title: 'Sholat Subuh',
              icon: LucideIcons.sunrise,
              done: true,
            ),
            DashboardHabitItem(
              title: 'Tilawah',
              icon: LucideIcons.bookOpen,
              done: false,
            ),
          ],
          totalHabits: 6,
          doneHabits: 4,
          onCalendarTap: () {},
          onHabitTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('67% hari ini'), findsOneWidget);
  });

  testWidgets(
    'tekan lama kartu Kalender memunculkan intip kalender dan jadwal per tanggal saat diklik',
    (tester) async {
      var calendarOpened = false;
      await tester.pumpWidget(
        buildApp(
          DashboardShortcutCards(
            date: DateTime(2026, 10, 27),
            habits: sampleHabits,
            onCalendarTap: () => calendarOpened = true,
            onHabitTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jadwal'), findsOneWidget);
      expect(find.text('Oktober 2026'), findsNothing);

      await tester.longPress(find.text('Jadwal'));
      await tester.pumpAndSettle();

      expect(find.text('Oktober 2026'), findsOneWidget);
      expect(find.text('Selasa, 27 Oktober'), findsOneWidget);
      expect(find.text('Min'), findsOneWidget);
      expect(find.text('Sen'), findsOneWidget);
      expect(find.text('Jadwal Hari Ini'), findsOneWidget);
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Grup Khatam'), findsOneWidget);
      expect(find.text('Juz 27 • Az-Zariyat 31 – Al-Hadid 29'), findsOneWidget);
      expect(find.text('Buka Kalender Penuh'), findsOneWidget);
      expect(find.text('Selesai'), findsNothing);

      await tester.tap(find.text('10').last);
      await tester.pumpAndSettle();

      expect(find.text('Jadwal 10 Oktober'), findsOneWidget);
      expect(find.text('Juz 10 • Al-Anfal 41 – At-Taubah 92'), findsOneWidget);
      expect(find.byIcon(LucideIcons.checkCheck), findsWidgets);

      await tester.tap(find.text('Buka Kalender Penuh'));
      await tester.pumpAndSettle();

      expect(calendarOpened, isTrue);
      expect(find.text('Oktober 2026 • Jadwal Tilawah'), findsNothing);
    },
  );
}
