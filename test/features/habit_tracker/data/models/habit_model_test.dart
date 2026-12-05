import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/habit_tracker/data/models/habit_model.dart';
import 'package:qurafy_app/features/habit_tracker/data/models/prayer_checklist_model.dart';
import 'package:qurafy_app/features/habit_tracker/domain/entities/habit.dart';

void main() {
  group('HabitDayModel.fromJson', () {
    test('maps prayers and habits from §12.1 payload', () {
      final day = HabitDayModel.fromJson({
        'prayers': {
          'date': '2026-11-05',
          'total': 5,
          'doneCount': 1,
          'items': [
            {
              'prayerKey': 'subuh',
              'title': 'Subuh',
              'iconKey': 'sunrise',
              'done': true,
            },
            {
              'prayerKey': 'dzuhur',
              'title': 'Dzuhur',
              'iconKey': 'sun',
              'done': false,
            },
          ],
        },
        'habits': [
          {
            'id': 'h-1',
            'title': 'Tilawah',
            'iconKey': 'bookOpen',
            'category': 'quran',
            'mode': 'increment',
            'scheduleLabel': 'Setelah Subuh',
            'target': 5,
            'targetUnit': 'halaman',
            'isPinned': true,
            'source': 'manual',
            'status': 'active',
            'streak': 12,
            'doneToday': false,
            'startDate': '2026-11-10',
            'reminderEnabled': true,
            'reminderTime': '05:00',
            'entries': [
              {'date': '2026-11-05', 'value': 3},
              {'date': '2026-11-04', 'value': 5},
            ],
          },
          {
            'id': 'h-2',
            'title': 'Dzikir',
            'iconKey': 'heart',
            'category': 'worship',
            'mode': 'done',
            'scheduleLabel': '',
            'target': null,
            'targetUnit': '',
            'isPinned': false,
            'source': 'derived_tilawah',
            'status': 'active',
            'streak': 0,
            'doneToday': true,
            'entries': [
              {'date': '2026-11-05', 'value': 1},
            ],
          },
        ],
      });

      final subuh = day.prayers.items.first;
      expect(day.prayers.items, hasLength(2));
      expect(day.prayers.doneCount, 1);
      expect(subuh.isPrayer, isTrue);
      expect(subuh.category, HabitCategory.prayer);
      expect(subuh.isDoneOn(DateTime.now()), isTrue);

      final tilawah = day.habits.first;
      expect(tilawah.mode, HabitMode.increment);
      expect(tilawah.category, HabitCategory.quran);
      expect(tilawah.streak, 12);
      expect(tilawah.doneToday, isFalse);
      expect(tilawah.startDate, '2026-11-10');
      expect(tilawah.isUpcomingOn(DateTime(2026, 11, 12)), isFalse);
      expect(tilawah.reminder?.enabled, isTrue);
      expect(tilawah.reminder?.time.label, '05:00');
      expect(tilawah.progressOn(DateTime(2026, 11, 5)), 3);
      expect(tilawah.completedDates, isEmpty);

      final dzikir = day.habits.last;
      expect(dzikir.mode, HabitMode.done);
      expect(dzikir.source, HabitSource.derivedTilawah);
      expect(dzikir.doneToday, isTrue);
      expect(dzikir.completedDates, contains('2026-11-05'));
    });

    test('missing prayers falls back to an empty checklist', () {
      final day = HabitDayModel.fromJson({'habits': []});

      expect(day.prayers.items, isEmpty);
      expect(day.prayers.total, 5);
      expect(day.isEmpty, isTrue);
    });
  });

  group('HabitModel.fromJson startDate', () {
    test('tanggal rusak atau kosong tidak melempar dan bukan mendatang', () {
      for (final raw in <Object?>[null, '', 'bukan-tanggal']) {
        final habit = HabitModel.fromJson({
          'id': 'h-x',
          'title': 'Dzikir',
          'iconKey': 'heart',
          'startDate': raw,
        });

        expect(habit.startDate, raw, reason: '$raw');
        expect(
          habit.isUpcomingOn(DateTime(2026, 11, 14)),
          isFalse,
          reason: '$raw',
        );
      }
    });
  });
}
