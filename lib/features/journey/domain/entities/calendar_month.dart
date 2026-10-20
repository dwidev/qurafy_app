import 'package:equatable/equatable.dart';

import '../../../analytics/domain/entities/analytics_duration.dart';
import '../../../quran/domain/entities/position.dart';

/// Sistem asal satu jadwal di kalender (`docs/api-contract.md` §11.0).
///
/// `habit` dicadangkan di kontrak tetapi belum pernah dipancarkan server
/// (belum ada sumber data habit), jadi klien boleh menerima `null`/string tak
/// dikenal tanpa gagal.
enum CalendarSystem {
  personalPlan('personalPlan'),
  group('group'),
  habit('habit');

  const CalendarSystem(this.wireValue);

  final String wireValue;

  static CalendarSystem fromWire(String? value) {
    switch (value) {
      case 'group':
        return CalendarSystem.group;
      case 'habit':
        return CalendarSystem.habit;
      case 'personalPlan':
      default:
        return CalendarSystem.personalPlan;
    }
  }
}

/// Strip juz — hanya terisi bila slot dimulai tepat di ayat pertama sebuah juz
/// (`docs/api-contract.md` §11.0).
class CalendarJuz extends Equatable {
  final String label;
  final int juz;

  const CalendarJuz({required this.label, required this.juz});

  @override
  List<Object?> get props => [label, juz];
}

/// Rollup durasi harian — bentuknya sama dengan objek durasi terpadu lain di
/// aplikasi (`seconds` sumber kebenaran, `minutes`/`hours` siap tampil).
class CalendarTotals extends Equatable {
  final int seconds;
  final int minutes;
  final double hours;
  final int pagesRead;
  final bool isTargetMet;

  const CalendarTotals({
    required this.seconds,
    required this.minutes,
    required this.hours,
    required this.pagesRead,
    required this.isTargetMet,
  });

  static const zero = CalendarTotals(
    seconds: 0,
    minutes: 0,
    hours: 0,
    pagesRead: 0,
    isTargetMet: false,
  );

  @override
  List<Object?> get props => [seconds, minutes, hours, pagesRead, isTargetMet];
}

/// Penanda mini satu schedule di sel grid bulanan (`GET /api/v1/calendar`
/// §11.1). Tanpa posisi ayat, `startTime`, `member`, atau `deepLink` — detail
/// ada di [CalendarDaySchedule] lewat endpoint `/day`.
class CalendarDayMarkSchedule extends Equatable {
  final CalendarSystem system;
  final String sourceId;
  final String sourceName;

  /// Status schedule — `completed`/`missed`/`today`/`upcoming`/`paused`
  /// (personal) atau turunan status grup (§11.0).
  final String status;

  final int dayNumber;
  final CalendarJuz? juz;

  const CalendarDayMarkSchedule({
    required this.system,
    required this.sourceId,
    required this.sourceName,
    required this.status,
    required this.dayNumber,
    this.juz,
  });

  @override
  List<Object?> get props => [
    system,
    sourceId,
    sourceName,
    status,
    dayNumber,
    juz,
  ];
}

/// Satu hari pada grid bulanan (`GET /api/v1/calendar` §11.1).
class CalendarDayMark extends Equatable {
  final DateTime date;
  final bool isToday;

  /// Penanda hari — tidak pernah `null`, kosong = `[]`.
  final List<CalendarDayMarkSchedule> schedules;

  final CalendarTotals totals;

  const CalendarDayMark({
    required this.date,
    required this.isToday,
    required this.schedules,
    required this.totals,
  });

  @override
  List<Object?> get props => [date, isToday, schedules, totals];
}

/// Bulan kalender utuh — `from`…`to` lengkap tanpa lubang, urut naik.
class CalendarMonth extends Equatable {
  final DateTime from;
  final DateTime to;
  final String timezone;
  final List<CalendarDayMark> days;

  const CalendarMonth({
    required this.from,
    required this.to,
    required this.timezone,
    required this.days,
  });

  @override
  List<Object?> get props => [from, to, timezone, days];
}

/// Satu hari pada strip mingguan (`GET /api/v1/calendar/week` §11.2).
class CalendarWeekDay extends Equatable {
  final DateTime date;
  final String dayName;
  final bool isToday;
  final bool hasContent;
  final List<CalendarSystem> systems;
  final CalendarJuz? juz;

  const CalendarWeekDay({
    required this.date,
    required this.dayName,
    required this.isToday,
    required this.hasContent,
    required this.systems,
    this.juz,
  });

  @override
  List<Object?> get props => [date, dayName, isToday, hasContent, systems, juz];
}

/// Strip mingguan — tepat 7 entri, `weekStart` selalu Senin.
class CalendarWeek extends Equatable {
  final DateTime weekStart;
  final DateTime weekEnd;
  final String timezone;
  final List<CalendarWeekDay> days;

  const CalendarWeek({
    required this.weekStart,
    required this.weekEnd,
    required this.timezone,
    required this.days,
  });

  @override
  List<Object?> get props => [weekStart, weekEnd, timezone, days];
}

/// Identitas anggota grup pada agenda harian.
class CalendarGroupMember extends Equatable {
  final String id;
  final String name;
  final String? image;

  const CalendarGroupMember({required this.id, required this.name, this.image});

  @override
  List<Object?> get props => [id, name, image];
}

/// Tautan navigasi schedule — menentukan ke mana kartu agenda diarahkan.
class CalendarDeepLink extends Equatable {
  final String kind;
  final String? scheduleId;
  final String? groupId;
  final String? slotId;

  const CalendarDeepLink({
    required this.kind,
    this.scheduleId,
    this.groupId,
    this.slotId,
  });

  @override
  List<Object?> get props => [kind, scheduleId, groupId, slotId];
}

/// Jadwal lengkap pada agenda harian (`GET /api/v1/calendar/day` §11.3).
class CalendarDaySchedule extends Equatable {
  final String id;
  final CalendarSystem system;
  final String sourceId;
  final String sourceName;
  final String title;
  final String subtitle;

  /// Status schedule — `completed`/`missed`/`today`/`upcoming`/`paused`
  /// (personal) atau `scheduled`/`taken`/`done`/`missed` (group).
  final String status;

  final int dayNumber;
  final String? startTime;
  final String? endTime;

  /// Key window sholat (`subuh`…`night`) atau `null` — server tidak mengirim
  /// label/jam, itu tanggung jawab klien (§11.0).
  final String? prayerWindow;

  final DateTime? startedAt;
  final DateTime? endedAt;
  final DateTime? completedAt;
  final Position? start;
  final Position? end;
  final int verseCount;
  final String estimatedReading;

  /// Durasi baca **aktual** (`readingDuration`, §11.3) — `null` bila belum
  /// dibaca atau porsi grup (yang tak punya durasi per-porsi).
  final AnalyticsDuration? readingDuration;
  final CalendarJuz? juz;

  /// Satu-satunya sumber "giliranmu" — jangan simpulkan dari [status].
  final bool isMine;
  final bool isOpenForRelay;
  final bool isOverdue;
  final CalendarGroupMember? member;
  final Position? resumeFrom;
  final CalendarDeepLink? deepLink;

  const CalendarDaySchedule({
    required this.id,
    required this.system,
    required this.sourceId,
    required this.sourceName,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.dayNumber,
    this.startTime,
    this.endTime,
    this.prayerWindow,
    this.startedAt,
    this.endedAt,
    this.completedAt,
    this.start,
    this.end,
    required this.verseCount,
    required this.estimatedReading,
    this.readingDuration,
    this.juz,
    required this.isMine,
    required this.isOpenForRelay,
    required this.isOverdue,
    this.member,
    this.resumeFrom,
    this.deepLink,
  });

  @override
  List<Object?> get props => [
    id,
    system,
    sourceId,
    sourceName,
    title,
    subtitle,
    status,
    dayNumber,
    startTime,
    endTime,
    prayerWindow,
    startedAt,
    endedAt,
    completedAt,
    start,
    end,
    verseCount,
    estimatedReading,
    readingDuration,
    juz,
    isMine,
    isOpenForRelay,
    isOverdue,
    member,
    resumeFrom,
    deepLink,
  ];
}

/// Plan/grup aktif pada tanggal itu yang **tidak** menghasilkan schedule
/// (mis. hari jeda) — dipakai klien untuk menampilkan "Hari jeda".
class CalendarPlan extends Equatable {
  final CalendarSystem system;
  final String sourceId;
  final String sourceName;
  final String status;
  final bool hasSchedulesToday;

  const CalendarPlan({
    required this.system,
    required this.sourceId,
    required this.sourceName,
    required this.status,
    required this.hasSchedulesToday,
  });

  @override
  List<Object?> get props => [
    system,
    sourceId,
    sourceName,
    status,
    hasSchedulesToday,
  ];
}

/// Agenda harian utuh (`GET /api/v1/calendar/day` §11.3).
class CalendarDay extends Equatable {
  final DateTime date;
  final DateTime? weekStart;
  final String timezone;
  final List<CalendarDaySchedule> schedules;

  /// `total` = len(schedules); `completed` = done/completed; `remaining` =
  /// total − completed − missed.
  final int total;
  final int completed;
  final int remaining;
  final int missed;

  final int groupMemberCount;
  final int groupDailyTargetPages;
  final List<CalendarPlan> plans;
  final CalendarTotals totals;

  const CalendarDay({
    required this.date,
    this.weekStart,
    required this.timezone,
    required this.schedules,
    required this.total,
    required this.completed,
    required this.remaining,
    required this.missed,
    required this.groupMemberCount,
    required this.groupDailyTargetPages,
    required this.plans,
    required this.totals,
  });

  @override
  List<Object?> get props => [
    date,
    weekStart,
    timezone,
    schedules,
    total,
    completed,
    remaining,
    missed,
    groupMemberCount,
    groupDailyTargetPages,
    plans,
    totals,
  ];
}
