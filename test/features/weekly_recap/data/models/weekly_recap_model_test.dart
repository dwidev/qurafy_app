import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/domain/entities/weekly_recap.dart';

Map<String, dynamic> _sampleJson({bool isEmpty = false}) {
  return {
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': isEmpty,
    'totalReading': isEmpty
        ? {"seconds": 0, "minutes": 0, "hours": 0.0}
        : {"seconds": 8100, "minutes": 135, "hours": 2.2},
    'totalPagesRead': isEmpty ? 0 : 30,
    'activeDays': isEmpty ? 0 : 5,
    'targetMetDays': isEmpty ? 0 : 4,
    'missedDays': isEmpty ? 0 : 1,
    'pausedDays': isEmpty ? 0 : 1,
    'dailyBreakdown': isEmpty
        ? List.generate(7, (i) {
            final dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
            return {
              'date': '2026-09-${28 + i}',
              'dayName': dayNames[i],
              'status': i == 0 ? 'today' : 'upcoming',
              'duration': {"seconds": 0, "minutes": 0, "hours": 0.0},
              'pagesRead': 0,
              'isTargetMet': false,
            };
          })
        : [
            {
              'date': '2026-09-28',
              'dayName': 'Sen',
              'status': 'completed',
              'duration': {"seconds": 1500, "minutes": 25, "hours": 0.4},
              'pagesRead': 6,
              'isTargetMet': true,
            },
            {
              'date': '2026-09-29',
              'dayName': 'Sel',
              'status': 'completed',
              'duration': {"seconds": 1200, "minutes": 20, "hours": 0.3},
              'pagesRead': 5,
              'isTargetMet': true,
            },
            {
              'date': '2026-09-30',
              'dayName': 'Rab',
              'status': 'paused',
              'duration': {"seconds": 0, "minutes": 0, "hours": 0.0},
              'pagesRead': 0,
              'isTargetMet': false,
            },
            {
              'date': '2026-10-01',
              'dayName': 'Kam',
              'status': 'missed',
              'duration': {"seconds": 0, "minutes": 0, "hours": 0.0},
              'pagesRead': 0,
              'isTargetMet': false,
            },
            {
              'date': '2026-10-02',
              'dayName': 'Jum',
              'status': 'completed',
              'duration': {"seconds": 1800, "minutes": 30, "hours": 0.5},
              'pagesRead': 7,
              'isTargetMet': true,
            },
            {
              'date': '2026-10-03',
              'dayName': 'Sab',
              'status': 'completed',
              'duration': {"seconds": 2100, "minutes": 35, "hours": 0.6},
              'pagesRead': 8,
              'isTargetMet': false,
            },
            {
              'date': '2026-10-04',
              'dayName': 'Min',
              'status': 'completed',
              'duration': {"seconds": 1500, "minutes": 25, "hours": 0.4},
              'pagesRead': 4,
              'isTargetMet': true,
            },
          ],
  };
}

void main() {
  test('parses filled recap from exact §8.4 contract JSON', () {
    final model = WeeklyRecapModel.fromJson(_sampleJson());

    expect(model.weekStart, '2026-09-28');
    expect(model.weekEnd, '2026-10-04');
    expect(model.weekLabel, '28 Sep - 4 Okt 2026');
    expect(model.isEmpty, isFalse);
    expect(model.totalReading.seconds, 8100);
    expect(model.totalReading.minutes, 135);
    expect(model.totalPagesRead, 30);
    expect(model.activeDays, 5);
    expect(model.targetMetDays, 4);
    expect(model.missedDays, 1);
    expect(model.pausedDays, 1);
    expect(model.dailyBreakdown, hasLength(7));

    final monday = model.dailyBreakdown.first;
    expect(monday.date, '2026-09-28');
    expect(monday.dayName, 'Sen');
    expect(monday.status, WeeklyDayStatus.completed);
    expect(monday.durationMinutes, 25);
    expect(monday.pagesRead, 6);
    expect(monday.isTargetMet, isTrue);

    expect(model.dailyBreakdown[2].status, WeeklyDayStatus.paused);
    expect(model.dailyBreakdown[3].status, WeeklyDayStatus.missed);
  });

  test('parses empty week', () {
    final model = WeeklyRecapModel.fromJson(_sampleJson(isEmpty: true));

    expect(model.isEmpty, isTrue);
    expect(model.dailyBreakdown, hasLength(7));
    expect(model.dailyBreakdown.first.status, WeeklyDayStatus.today);
    expect(model.dailyBreakdown.last.status, WeeklyDayStatus.upcoming);
  });

  test('unknown status falls back to missed instead of crashing', () {
    final json = _sampleJson();
    (json['dailyBreakdown'] as List).first['status'] = 'typo_status';
    final model = WeeklyRecapModel.fromJson(json);
    expect(model.dailyBreakdown.first.status, WeeklyDayStatus.missed);
  });

  test('round-trips toJson', () {
    final model = WeeklyRecapModel.fromJson(_sampleJson());
    final json = model.toJson();
    expect(json['weekStart'], '2026-09-28');
    expect((json['dailyBreakdown'] as List), hasLength(7));
    expect(WeeklyRecapModel.fromJson(json), equals(model));
  });

  test('parses sessions inside a schedule when provided', () {
    final json = _sampleJson();
    (json['dailyBreakdown'] as List).first['schedules'] = [
      {
        'scope': 'personal',
        'planName': 'Khatam Ramadhan #1',
        'duration': {"seconds": 1500, "minutes": 25, "hours": 0.4},
        'pagesRead': 6,
        'sessionCount': 2,
        'sessions': [
          {
            'sessionId': 's1',
            'scope': 'personal',
            'startedAt': '2026-09-28T05:10:00+07:00',
            'endedAt': '2026-09-28T05:20:00+07:00',
            'duration': {"seconds": 600, "minutes": 10, "hours": 0.2},
            'startPosition': {
              'page': 106,
              'surah': 5,
              'verse': 1,
              'juz': 6,
              'surahNameId': "Al-Ma'idah",
              'surahNameArabic': 'المائدة',
            },
            'endPosition': {
              'page': 109,
              'surah': 5,
              'verse': 20,
              'juz': 6,
              'surahNameId': "Al-Ma'idah",
              'surahNameArabic': 'المائدة',
            },
          },
          {
            'sessionId': 's2',
            'scope': 'personal',
            'startedAt': '2026-09-28T20:05:00+07:00',
            'endedAt': '2026-09-28T20:20:00+07:00',
            'duration': {"seconds": 900, "minutes": 15, "hours": 0.2},
            'startPosition': {
              'page': 109,
              'surah': 5,
              'verse': 20,
              'juz': 6,
              'surahNameId': "Al-Ma'idah",
              'surahNameArabic': 'المائدة',
            },
            'endPosition': {
              'page': 112,
              'surah': 5,
              'verse': 40,
              'juz': 6,
              'surahNameId': "Al-Ma'idah",
              'surahNameArabic': 'المائدة',
            },
          },
        ],
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final monday = model.dailyBreakdown.first;

    expect(monday.hasSessions, isTrue);
    final schedule = monday.personalSchedule!;
    expect(schedule.planName, 'Khatam Ramadhan #1');
    expect(schedule.sessionCount, 2);
    expect(schedule.duration.minutes, 25);
    expect(schedule.pagesRead, 6);
    expect(schedule.sessions, hasLength(2));

    final first = schedule.sessions.first;
    expect(first.duration.seconds, 600);
    expect(first.duration.minutes, 10);
    expect(first.positionLabel, "Al-Ma'idah 1 → 20");
    expect(first.timeRange, '05:10 – 05:20');

    final roundTripped = WeeklyRecapModel.fromJson(model.toJson());
    expect(roundTripped, equals(model));
  });

  test('single session schedule has sessionCount 1', () {
    final json = _sampleJson();
    (json['dailyBreakdown'] as List).first['schedules'] = [
      {
        'scope': 'personal',
        'sessionCount': 1,
        'sessions': [
          {
            'sessionId': 's1',
            'scope': 'personal',
            'startedAt': '2026-09-28T05:10:00+07:00',
            'endedAt': '2026-09-28T05:20:00+07:00',
            'duration': {"seconds": 600, "minutes": 10, "hours": 0.2},
          },
        ],
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final monday = model.dailyBreakdown.first;

    expect(monday.hasSessions, isTrue);
    final schedule = monday.personalSchedule!;
    expect(schedule.sessionCount, 1);
    expect(schedule.sessions, hasLength(1));
    expect(schedule.sessions.single.sessionId, 's1');
    expect(schedule.sessions.single.scope, WeeklyRecapScope.personal);
  });

  test('uses surah name as fallback when positions are absent', () {
    final json = _sampleJson();
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    first['schedules'] = [
      {
        'scope': 'personal',
        'surahNameId': "Al-Ma'idah",
        'surahNameArabic': 'المائدة',
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final schedule = model.dailyBreakdown.first.personalSchedule!;

    expect(schedule.formattedVerseRange, "Al-Ma'idah");
    expect(schedule.formattedArabicRange, 'المائدة');
  });

  test('parses plan progress inside a schedule (dayNumber, totalDays)', () {
    final json = _sampleJson();
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    first['schedules'] = [
      {
        'scope': 'personal',
        'planName': 'Khatam Ramadhan #1',
        'dayNumber': 1,
        'totalDays': 30,
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final schedule = model.dailyBreakdown.first.personalSchedule!;

    expect(schedule.planName, 'Khatam Ramadhan #1');
    expect(schedule.dayNumber, 1);
    expect(schedule.totalDays, 30);
    expect(schedule.dayProgressLabel, 'Hari 1 dari 30');

    // Hari tanpa jadwal tidak membawa `schedules` sama sekali (§8.3 omitempty).
    expect(model.dailyBreakdown[1].schedules, isEmpty);
    expect(model.dailyBreakdown[1].personalSchedule, isNull);

    final roundTripped = WeeklyRecapModel.fromJson(model.toJson());
    expect(roundTripped, equals(model));
  });

  test('days without schedules default to empty list', () {
    final model = WeeklyRecapModel.fromJson(_sampleJson());
    for (final day in model.dailyBreakdown) {
      expect(day.hasSessions, isFalse);
      expect(day.schedules, isEmpty);
    }
  });

  test('parses status incomplete dan completedDays (contract §8.3)', () {
    final json = _sampleJson();
    json['completedDays'] = 4;
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    first['status'] = 'incomplete';

    final model = WeeklyRecapModel.fromJson(json);

    expect(model.completedDays, 4);
    expect(model.dailyBreakdown.first.status, WeeklyDayStatus.incomplete);

    final roundTripped = WeeklyRecapModel.fromJson(model.toJson());
    expect(roundTripped, equals(model));
  });

  test('scope sesi terbaca group, bukan ditebak dari field lain', () {
    final json = _sampleJson();
    (json['dailyBreakdown'] as List).first['schedules'] = [
      {
        'scope': 'group',
        'planName': 'Khatam Bareng Keluarga',
        'sessionCount': 1,
        'sessions': [
          {
            'sessionId': 'g1',
            'scope': 'group',
            'startedAt': '2026-09-28T20:05:00+07:00',
            'endedAt': '2026-09-28T20:10:00+07:00',
            'duration': {"seconds": 300, "minutes": 5, "hours": 0.1},
          },
        ],
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final schedule = model.dailyBreakdown.first.groupSchedule!;

    expect(schedule.isGroup, isTrue);
    expect(schedule.planName, 'Khatam Bareng Keluarga');
    expect(schedule.sessions.single.scope, WeeklyRecapScope.group);
    // Entri grup tidak pernah punya personalSchedule.
    expect(model.dailyBreakdown.first.personalSchedule, isNull);
  });

  test('reflection hanya dibaca dari entri personal, tidak dari grup', () {
    final json = _sampleJson();
    (json['dailyBreakdown'] as List).first['schedules'] = [
      {
        'scope': 'group',
        'reflection': {'feelingEmoji': '🙂', 'feelingLabel': 'Biasa'},
      },
      {
        'scope': 'personal',
        'reflection': {'feelingEmoji': '🤲', 'feelingLabel': 'Tenang'},
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final day = model.dailyBreakdown.first;

    expect(day.hasReflection, isTrue);
    expect(day.personalSchedule!.reflection!.feelingLabel, 'Tenang');
    expect(day.groupSchedule!.reflection!.feelingLabel, 'Biasa');
  });

  test('menit grup memakai groupDuration, bukan entri jadwal', () {
    // Contract §8.3 menjamin `totalReading.seconds` = jumlah
    // `dailyBreakdown[].duration.seconds` + `groupDuration.seconds`.
    //
    // `schedules[group].duration` bisa LEBIH KECIL dari `groupDuration` hari
    // itu, karena entri jadwal hanya memuat sesi milik jadwal tersebut,
    // sedangkan level hari memuat semua sesi grup yang `startedAt`-nya jatuh
    // pada tanggal itu — termasuk sesi porsi hari lain yang dikerjakan lewat
    // tengah malam.
    //
    // Kasus nyata: Sabtu punya `groupDuration` 334s (6 menit) tetapi entri
    // jadwal grup hanya 324s (5 menit); selisih 10s berasal dari dua sesi
    // Jumat yang dikerjakan pada 24 Okt.
    //
    // Memakai entri jadwal untuk grafik akan merusak jaminan itu: jumlah
    // kolom pekan tidak lagi sama dengan `totalReading`, sehingga pengguna
    // yang menjumlahkan sendiri menemukan ketidakcocokan.
    final model = WeeklyRecapModel.fromJson({
      'weekStart': '2026-10-24',
      'weekEnd': '2026-10-30',
      'weekLabel': '24 - 30 Okt 2026',
      'isEmpty': false,
      'totalReading': {'seconds': 1254, 'minutes': 21, 'hours': 0.3},
      'totalPersonalReading': {'seconds': 920, 'minutes': 15, 'hours': 0.3},
      'totalGroupReading': {'seconds': 334, 'minutes': 6, 'hours': 0.1},
      'totalPagesRead': 25,
      'activeDays': 1,
      'targetMetDays': 1,
      'missedDays': 0,
      'pausedDays': 0,
      'dailyBreakdown': [
        {
          'date': '2026-10-24',
          'dayName': 'Sab',
          'status': 'completed',
          'duration': {'seconds': 920, 'minutes': 15, 'hours': 0.3},
          'groupDuration': {'seconds': 334, 'minutes': 6, 'hours': 0.1},
          'pagesRead': 7,
          'groupPagesRead': 18,
          'isTargetMet': true,
          'schedules': [
            {
              'scope': 'personal',
              'duration': {'seconds': 920, 'minutes': 15, 'hours': 0.3},
              'pagesRead': 7,
              'sessionCount': 1,
            },
            {
              'scope': 'group',
              'duration': {'seconds': 324, 'minutes': 5, 'hours': 0.1},
              'pagesRead': 18,
              'sessionCount': 1,
            },
          ],
        },
      ],
    });

    final day = model.dailyBreakdown.first;

    // Yang dipakai UI adalah angka level hari, yang menjumlah ke total.
    expect(day.groupMinutes, 6);
    expect(day.groupMinutes, day.groupDuration.minutes);

    // Entri jadwal tetap tersedia dan memang berbeda — blok jadwal memakainya
    // apa adanya, dan selisih itu disengaja.
    expect(day.groupSchedule!.duration.minutes, 5);

    // Jaminan contract: jumlah segmen hari itu sama dengan total pekan.
    final totalSeconds = day.duration.seconds + day.groupDuration.seconds;
    expect(totalSeconds, model.totalReading.seconds);

    // Bila UI memakai entri jadwal, jumlahnya jadi lebih kecil dari total.
    final ifScheduleUsed =
        day.duration.seconds + day.groupSchedule!.duration.seconds;
    expect(ifScheduleUsed, isNot(model.totalReading.seconds));
  });
}
