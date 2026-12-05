import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/domain/entities/weekly_recap.dart';

/// Entri jadwal personal untuk fixture hari.
///
/// Angka harian **hanya** hidup di sini: contract §8.3 menghapus `duration`,
/// `groupDuration`, `pagesRead`, dan `groupPagesRead` dari level hari.
Map<String, dynamic> _personalSchedule({
  required int seconds,
  required int pages,
  int? dayNumber,
  int? totalDays,
}) {
  final entry = <String, dynamic>{
    'scope': 'personal',
    'planName': 'Khatam Ramadhan #1',
    'startPosition': {
      'page': 106,
      'surah': 5,
      'verse': 1,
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
    'duration': {
      'seconds': seconds,
      'minutes': (seconds / 60).round(),
      'hours': (seconds / 3600 * 10).round() / 10,
    },
    'pagesRead': pages,
    'sessionCount': seconds > 0 ? 1 : 0,
    'sessions': const <Map<String, dynamic>>[],
  };
  // `dayNumber`/`totalDays` hanya ada pada entri personal dan ikut omitempty.
  if (dayNumber != null) entry['dayNumber'] = dayNumber;
  if (totalDays != null) entry['totalDays'] = totalDays;
  return entry;
}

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
              'isTargetMet': false,
            };
          })
        : [
            {
              'date': '2026-09-28',
              'dayName': 'Sen',
              'status': 'completed',
              'isTargetMet': true,
              'schedules': [_personalSchedule(seconds: 1500, pages: 6)],
            },
            {
              'date': '2026-09-29',
              'dayName': 'Sel',
              'status': 'completed',
              'isTargetMet': true,
              'schedules': [_personalSchedule(seconds: 1200, pages: 5)],
            },
            {
              'date': '2026-09-30',
              'dayName': 'Rab',
              'status': 'paused',
              'isTargetMet': false,
            },
            {
              'date': '2026-10-01',
              'dayName': 'Kam',
              'status': 'missed',
              'isTargetMet': false,
            },
            {
              'date': '2026-10-02',
              'dayName': 'Jum',
              'status': 'completed',
              'isTargetMet': true,
              'schedules': [_personalSchedule(seconds: 1800, pages: 7)],
            },
            {
              'date': '2026-10-03',
              'dayName': 'Sab',
              'status': 'completed',
              'isTargetMet': false,
              'schedules': [_personalSchedule(seconds: 2100, pages: 8)],
            },
            {
              'date': '2026-10-04',
              'dayName': 'Min',
              'status': 'completed',
              'isTargetMet': true,
              'schedules': [_personalSchedule(seconds: 1500, pages: 4)],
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
    // timeRange sengaja memakai waktu lokal perangkat (hasil kirim server
    // hanya menetapkan instan), jadi ekspektasi dihitung dari instan yang sama
    // agar test deterministik di zona mesin mana pun.
    final localStart = DateTime.parse('2026-09-28T05:10:00+07:00').toLocal();
    final localEnd = DateTime.parse('2026-09-28T05:20:00+07:00').toLocal();
    String hhmm(DateTime dt) =>
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
    expect(first.timeRange, '${hhmm(localStart)} – ${hhmm(localEnd)}');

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

  test('nama surah hanya dibaca dari posisi, bukan level entri (§8.3)', () {
    final json = _sampleJson();
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    // Kontrak mengirim nama surah **di dalam** posisi saja. Field level entri
    // sudah dihapus; bila server lama masih mengirimnya, nilainya harus
    // diabaikan agar tidak ada dua sumber kebenaran.
    first['schedules'] = [
      {
        'scope': 'personal',
        'surahNameId': 'Nama Salah',
        'surahNameArabic': 'خطأ',
        'startPosition': {
          'page': 106,
          'surah': 5,
          'verse': 1,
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
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final schedule = model.dailyBreakdown.first.personalSchedule!;

    expect(schedule.formattedVerseRange, "Al-Ma'idah 1 → 40");
    expect(schedule.formattedArabicRange, 'المائدة');
  });

  test('entri tanpa posisi tidak mengarang nama surah', () {
    final json = _sampleJson();
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    // Entri grup fallback (dibangun dari total tanpa baris jadwal) memang
    // tidak membawa posisi. Namanya tidak boleh dikarang dari mana pun.
    first['schedules'] = [
      {'scope': 'group', 'pagesRead': 6, 'sessionCount': 0},
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final schedule = model.dailyBreakdown.first.groupSchedule!;

    expect(schedule.formattedVerseRange, '');
    expect(schedule.formattedArabicRange, '');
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
    // Indeks 2 & 3 adalah hari `paused`/`missed` di fixture.
    expect(model.dailyBreakdown[2].schedules, isEmpty);
    expect(model.dailyBreakdown[2].personalSchedule, isNull);
    expect(model.dailyBreakdown[3].schedules, isEmpty);

    final roundTripped = WeeklyRecapModel.fromJson(model.toJson());
    expect(roundTripped, equals(model));
  });

  test('days without schedules default to empty list', () {
    // Pekan kosong: tidak ada hari yang punya jadwal sama sekali.
    final model = WeeklyRecapModel.fromJson(_sampleJson(isEmpty: true));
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

  test('angka harian dijumlah dari schedules[], bukan field level hari', () {
    // Contract §8.3 menghapus `duration`/`groupDuration`/`pagesRead`/
    // `groupPagesRead` dari level hari. Satu-satunya sumber angka per hari
    // adalah `schedules[]`, dan `totalReading.seconds` dijamin sama dengan
    // jumlah **seluruh** `schedules[].duration.seconds` sepekan.
    //
    // Payload di bawah sengaja masih membawa field level hari berisi angka
    // **palsu** (999 detik) untuk membuktikan field itu benar-benar diabaikan.
    final model = WeeklyRecapModel.fromJson({
      'weekStart': '2026-10-24',
      'weekEnd': '2026-10-30',
      'weekLabel': '24 - 30 Okt 2026',
      'isEmpty': false,
      'totalReading': {'seconds': 1244, 'minutes': 21, 'hours': 0.3},
      'totalPersonalReading': {'seconds': 920, 'minutes': 15, 'hours': 0.3},
      'totalGroupReading': {'seconds': 324, 'minutes': 5, 'hours': 0.1},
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
          'isTargetMet': true,
          // Angka level hari yang sudah tidak dipakai kontrak — harus diabaikan.
          'duration': {'seconds': 999, 'minutes': 17, 'hours': 0.3},
          'groupDuration': {'seconds': 999, 'minutes': 17, 'hours': 0.3},
          'pagesRead': 99,
          'groupPagesRead': 99,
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

    // Angka personal & grup dijumlah dari entri jadwal, bukan dari field lama.
    expect(day.durationMinutes, 15);
    expect(day.groupMinutes, 5);
    expect(day.pagesRead, 7);
    expect(day.groupPagesRead, 18);

    // `groupMinutes` sekarang turunan, jadi konsisten dengan entri jadwal.
    expect(day.groupMinutes, day.groupSchedule!.duration.minutes);

    // Jaminan contract §8.3: jumlah seluruh segmen = total pekan.
    final sumOfSchedules = day.schedules.fold<int>(
      0,
      (sum, s) => sum + s.duration.seconds,
    );
    expect(sumOfSchedules, model.totalReading.seconds);
    expect(day.duration.seconds + day.groupDuration.seconds, 1244);
  });

  test('hari tanpa entri jadwal tidak punya angka, tapi tidak crash', () {
    final model = WeeklyRecapModel.fromJson(_sampleJson());
    // Hari `paused`/`missed` tidak mengirim `schedules` (§8.3 omitempty).
    final pausedDay = model.dailyBreakdown[2];

    expect(pausedDay.schedules, isEmpty);
    expect(pausedDay.durationMinutes, 0);
    expect(pausedDay.groupMinutes, 0);
    expect(pausedDay.pagesRead, 0);
    expect(pausedDay.hasReading, isFalse);
    expect(pausedDay.hasGroupReading, isFalse);
  });

  test('hari yang hanya dibaca grup tetap dihitung punya bacaan', () {
    final json = _sampleJson();
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    first['schedules'] = [
      {
        'scope': 'group',
        'planName': 'Khatam Bareng Keluarga',
        'duration': {'seconds': 300, 'minutes': 5, 'hours': 0.1},
        'pagesRead': 6,
        'sessionCount': 1,
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final day = model.dailyBreakdown.first;

    expect(day.hasReading, isTrue);
    expect(day.hasGroupReading, isTrue);
    expect(day.groupMinutes, 5);
    // Personal tetap nol: hari itu tidak punya entri personal berangka.
    expect(day.durationMinutes, 0);
  });

  test('dayNumber/totalDays hanya berlaku untuk entri personal (§8.3)', () {
    final json = _sampleJson();
    final first =
        (json['dailyBreakdown'] as List).first as Map<String, dynamic>;
    first['schedules'] = [
      {
        'scope': 'personal',
        'dayNumber': 1,
        'totalDays': 30,
        'duration': {'seconds': 600, 'minutes': 10, 'hours': 0.2},
        'pagesRead': 3,
        'sessionCount': 1,
      },
      {
        // Server tidak mengirim nomor hari pada entri grup; bila ada pun
        // labelnya harus kosong karena porsi estafet tidak punya nomor hari.
        'scope': 'group',
        'dayNumber': 3,
        'totalDays': 30,
        'duration': {'seconds': 300, 'minutes': 5, 'hours': 0.1},
        'pagesRead': 2,
        'sessionCount': 1,
      },
    ];

    final model = WeeklyRecapModel.fromJson(json);
    final day = model.dailyBreakdown.first;

    expect(day.personalSchedule!.dayProgressLabel, 'Hari 1 dari 30');
    expect(day.groupSchedule!.dayProgressLabel, '');
  });
}
