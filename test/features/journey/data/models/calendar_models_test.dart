import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/journey/data/models/calendar_day_mark_model.dart';
import 'package:qurafy_app/features/journey/data/models/calendar_day_model.dart';
import 'package:qurafy_app/features/journey/data/models/calendar_month_model.dart';
import 'package:qurafy_app/features/journey/data/models/calendar_week_model.dart';
import 'package:qurafy_app/features/journey/domain/entities/calendar_month.dart';

/// Fixture §11.1 — `GET /api/v1/calendar` (dua hari: satu berisi, satu kosong).
const Map<String, dynamic> _monthJson = {
  'from': '2026-10-01',
  'to': '2026-10-31',
  'timezone': 'Asia/Jakarta',
  'days': [
    {
      'date': '2026-10-12',
      'isToday': true,
      'schedules': [
        {
          'system': 'personalPlan',
          'sourceId': 'plan-1',
          'sourceName': 'Khatam Ramadhan',
          'status': 'today',
          'dayNumber': 7,
          'juz': {'label': 'Juz 2', 'juz': 2},
        },
        {
          'system': 'group',
          'sourceId': 'grp-1',
          'sourceName': 'Juz 4 Bareng',
          'status': 'today',
          'dayNumber': 2,
          'juz': null,
        },
      ],
      'habits': [
        {
          'id': 'habit-1',
          'title': 'Tilawah Al-Qur\'an',
          'iconKey': 'bookOpen',
          'mode': 'increment',
          'value': 5,
          'target': 5,
          'status': 'done',
        },
      ],
      'totals': {
        'seconds': 900,
        'minutes': 15,
        'hours': 0.3,
        'pagesRead': 4,
        'isTargetMet': true,
      },
    },
    {
      'date': '2026-10-13',
      'isToday': false,
      'schedules': <dynamic>[],
      'habits': <dynamic>[],
      'totals': {
        'seconds': 0,
        'minutes': 0,
        'hours': 0,
        'pagesRead': 0,
        'isTargetMet': false,
      },
    },
  ],
};

/// Fixture §11.2 — `GET /api/v1/calendar/week`.
const Map<String, dynamic> _weekJson = {
  'weekStart': '2026-10-12',
  'weekEnd': '2026-10-18',
  'timezone': 'Asia/Jakarta',
  'days': [
    {
      'date': '2026-10-12',
      'dayName': 'Sen',
      'isToday': true,
      'hasContent': true,
      'systems': ['personalPlan', 'group'],
      'juz': {'label': 'Juz 2', 'juz': 2},
    },
    {
      'date': '2026-10-14',
      'dayName': 'Rab',
      'isToday': false,
      'hasContent': false,
      'systems': <dynamic>[],
      'juz': null,
    },
  ],
};

/// Fixture §11.3 — `GET /api/v1/calendar/day` (personal + group).
const Map<String, dynamic> _dayJson = {
  'date': '2026-10-12',
  'weekStart': '2026-10-12',
  'timezone': 'Asia/Jakarta',
  'schedules': [
    {
      'id': 'sched-1',
      'system': 'personalPlan',
      'sourceId': 'plan-1',
      'sourceName': 'Khatam Ramadhan',
      'title': 'Hal. 29–32',
      'subtitle': 'QS. Al-Baqarah: 142–176 · Juz 2',
      'status': 'today',
      'dayNumber': 7,
      'startTime': null,
      'endTime': null,
      'prayerWindow': 'subuh',
      'startedAt': '2026-10-12T05:04:00+07:00',
      'endedAt': '2026-10-12T05:19:00+07:00',
      'completedAt': '2026-10-12T05:19:00+07:00',
      'start': {
        'page': 29,
        'surah': 2,
        'verse': 142,
        'juz': 2,
        'surahNameId': 'Al-Baqarah',
        'surahNameArabic': 'البقرة',
      },
      'end': {
        'page': 32,
        'surah': 2,
        'verse': 176,
        'juz': 2,
        'surahNameId': 'Al-Baqarah',
        'surahNameArabic': 'البقرة',
      },
      'verseCount': 35,
      'estimatedReading': '9 mnt',
      'readingDuration': {'seconds': 900, 'minutes': 15, 'hours': 0.3},
      'juz': {'label': 'Juz 2', 'juz': 2},
      'isMine': true,
      'isOpenForRelay': false,
      'isOverdue': false,
      'member': null,
      'resumeFrom': null,
      'deepLink': {'kind': 'personalSchedule', 'scheduleId': 'sched-1'},
    },
    {
      'id': 'slot-1',
      'system': 'group',
      'sourceId': 'grp-1',
      'sourceName': 'Juz 4 Bareng',
      'title': 'Porsi 3',
      'subtitle': 'QS. Al-Baqarah: 176–200',
      'status': 'taken',
      'dayNumber': 2,
      'startTime': '20:00',
      'endTime': '20:30',
      'prayerWindow': null,
      'startedAt': null,
      'endedAt': null,
      'completedAt': null,
      'start': {
        'page': 32,
        'surah': 2,
        'verse': 176,
        'juz': 2,
        'surahNameId': 'Al-Baqarah',
        'surahNameArabic': 'البقرة',
      },
      'end': {
        'page': 36,
        'surah': 2,
        'verse': 200,
        'juz': 2,
        'surahNameId': 'Al-Baqarah',
        'surahNameArabic': 'البقرة',
      },
      'verseCount': 25,
      'estimatedReading': '7 mnt',
      'juz': null,
      'isMine': true,
      'isOpenForRelay': false,
      'isOverdue': false,
      'member': {
        'id': 'm-1',
        'name': 'Faru',
        'image': 'https://storage.example.com/avatars/faru.jpg',
      },
      'resumeFrom': null,
      'deepLink': {'kind': 'groupSlot', 'groupId': 'grp-1', 'slotId': 'slot-1'},
    },
  ],
  'habits': [
    {
      'id': 'habit-1',
      'title': 'Tilawah Al-Qur\'an',
      'iconKey': 'bookOpen',
      'mode': 'increment',
      'value': 5,
      'target': 5,
      'status': 'done',
    },
    {
      'id': 'habit-2',
      'title': 'Minum air',
      'iconKey': 'droplet',
      'mode': 'increment',
      'value': 2,
      'target': 8,
      'status': 'inProgress',
    },
  ],
  'counts': {'total': 2, 'completed': 0, 'remaining': 2, 'missed': 0},
  'groupInfo': {'groupId': 'grp-1', 'memberCount': 30, 'dailyTargetPages': 4},
  'plans': [
    {
      'system': 'personalPlan',
      'sourceId': 'plan-1',
      'sourceName': 'Khatam Ramadhan',
      'status': 'today',
      'hasSchedulesToday': true,
    },
  ],
  'totals': {
    'seconds': 900,
    'minutes': 15,
    'hours': 0.3,
    'pagesRead': 4,
    'isTargetMet': true,
  },
};

void main() {
  group('CalendarMonthModel.fromJson (§11.1)', () {
    test('memetakan from/to/timezone dan hari lengkap', () {
      final model = CalendarMonthModel.fromJson(_monthJson);

      expect(model.from, DateTime(2026, 10, 1));
      expect(model.to, DateTime(2026, 10, 31));
      expect(model.timezone, 'Asia/Jakarta');
      expect(model.days, hasLength(2));
    });

    test('hari pertama berisi juz & totals, hari kedua kosong', () {
      final model = CalendarMonthModel.fromJson(_monthJson);

      final first = model.days[0];
      expect(first.isToday, isTrue);
      expect(first.schedules, hasLength(2));
      expect(first.schedules[0].juz, isNotNull);
      expect(first.schedules[0].juz!.juz, 2);
      expect(first.totals.pagesRead, 4);
      expect(first.totals.isTargetMet, isTrue);
      expect(first.habits, hasLength(1));
      expect(first.habits.first.title, 'Tilawah Al-Qur\'an');
      expect(first.habits.first.isDone, isTrue);

      final second = model.days[1];
      expect(second.isToday, isFalse);
      expect(second.schedules, isEmpty);
      expect(second.habits, isEmpty);
      expect(second.totals.pagesRead, 0);
      expect(second.totals.isTargetMet, isFalse);
    });

    test('field hilang tidak menjatuhkan parsing', () {
      final model = CalendarDayMarkModel.fromJson({'date': '2026-10-12'});

      expect(model.isToday, isFalse);
      expect(model.schedules, isEmpty);
      expect(model.habits, isEmpty);
      expect(model.totals.pagesRead, 0);
    });
  });

  group('CalendarWeekModel.fromJson (§11.2)', () {
    test('memetakan weekStart/weekEnd dan 7 hari', () {
      final model = CalendarWeekModel.fromJson(_weekJson);

      expect(model.weekStart, DateTime(2026, 10, 12));
      expect(model.weekEnd, DateTime(2026, 10, 18));
      expect(model.days, hasLength(2));

      final first = model.days[0];
      expect(first.dayName, 'Sen');
      expect(first.systems, contains(CalendarSystem.personalPlan));
      expect(first.juz, isNotNull);

      final second = model.days[1];
      expect(second.hasContent, isFalse);
      expect(second.systems, isEmpty);
      expect(second.juz, isNull);
    });
  });

  group('CalendarDayModel.fromJson (§11.3)', () {
    test('memetakan jadwal personal lengkap dengan posisi', () {
      final model = CalendarDayModel.fromJson(_dayJson);

      expect(model.date, DateTime(2026, 10, 12));
      expect(model.schedules, hasLength(2));
      expect(model.total, 2);
      expect(model.groupMemberCount, 30);
      expect(model.groupDailyTargetPages, 4);
      expect(model.plans, hasLength(1));
      expect(model.habits, hasLength(2));
      expect(model.habits.first.status, 'done');
      expect(model.habits.last.isDone, isFalse);
      expect(model.habits.last.value, 2);
      expect(model.habits.last.target, 8);
    });

    test('jadwal personal punya prayerWindow dan deepLink schedule', () {
      final model = CalendarDayModel.fromJson(_dayJson);
      final personal = model.schedules[0];

      expect(personal.system, CalendarSystem.personalPlan);
      expect(personal.prayerWindow, 'subuh');
      expect(personal.start, isNotNull);
      expect(personal.start!.juz, 2);
      expect(personal.deepLink!.kind, 'personalSchedule');
      expect(personal.deepLink!.scheduleId, 'sched-1');
      expect(personal.member, isNull);
      expect(personal.readingDuration, isNotNull);
      expect(personal.readingDuration!.seconds, 900);
      expect(personal.readingDuration!.minutes, 15);
    });

    test('jadwal grup punya member dan deepLink slot', () {
      final model = CalendarDayModel.fromJson(_dayJson);
      final group = model.schedules[1];

      expect(group.system, CalendarSystem.group);
      expect(group.isMine, isTrue);
      expect(group.member, isNotNull);
      expect(group.member!.name, 'Faru');
      expect(group.deepLink!.kind, 'groupSlot');
      expect(group.deepLink!.slotId, 'slot-1');
    });
  });
}
