import 'package:equatable/equatable.dart';

import 'group_weekly_activity_bar.dart';
import 'khatam_group_member.dart';
import 'khatam_relay_slot.dart';
import '../../../quran/domain/entities/position.dart';

/// Sebaran status porsi pada papan giliran (mode Estafet).
///
/// Angka-arahan, bukan peringkat: hanya menghitung berapa porsi di tiap status.
class KhatamSlotBreakdown extends Equatable {
  final int done;
  final int taken;
  final int scheduled;
  final int missed;
  final int open;

  const KhatamSlotBreakdown({
    required this.done,
    required this.taken,
    required this.scheduled,
    required this.missed,
    required this.open,
  });

  int get total => done + taken + scheduled + missed + open;

  /// Bagian dari total, 0–1. Nol bila [total] nol (menghindari bagi nol).
  double ratio(int count) => total == 0 ? 0 : count / total;

  @override
  List<Object?> get props => [done, taken, scheduled, missed, open];
}

/// Satu titik pada grafik progres kolektif (per hari).
class KhatamProgressPoint extends Equatable {
  final DateTime date;

  /// Progres kolektif grup pada hari itu, 0–100.
  final int percent;

  const KhatamProgressPoint({required this.date, required this.percent});

  @override
  List<Object?> get props => [date, percent];
}

/// Satu titik "penyelesaian harian": seberapa tuntas bacaan **hari itu saja**.
///
/// Beda dari [KhatamProgressPoint] yang **kumulatif** (naik terus mendekati
/// 100%): ini berdiri sendiri per hari — bisa naik-turun mengikuti irama
/// aktivitas grup. Diturunkan dari [KhatamReadingDetail] tiap anggota, bukan
/// dari `progress` wire, karena kontrak tak mengirim seri harian terpisah.
class KhatamDailyCompletion extends Equatable {
  final DateTime date;

  /// Bacaan tuntas ÷ seluruh bacaan bertanggal sama pada hari itu, 0–100.
  final int percent;

  const KhatamDailyCompletion({required this.date, required this.percent});

  @override
  List<Object?> get props => [date, percent];
}

/// Ringkasan kontribusi satu anggota — **tanpa peringkat**.
///
/// Tidak ada urutan "siapa paling rajin". Field di sini hanya fakta tentang
/// anggota itu sendiri, dan seluruh angka progres tetap tunduk pada consent:
/// anggota tanpa consent ([KhatamGroupMember.hasConsent] `false`) tidak
/// membawa angka apa pun.
class KhatamMemberContribution extends Equatable {
  final KhatamGroupMember member;

  /// Jumlah porsi yang sudah dituntaskan anggota ini.
  final int portionsDone;

  /// Jumlah porsi yang pernah terbuka dan diambilnya.
  final int portionsTaken;

  const KhatamMemberContribution({
    required this.member,
    required this.portionsDone,
    required this.portionsTaken,
  });

  @override
  List<Object?> get props => [member, portionsDone, portionsTaken];
}

/// Sebaran **jam sesi baca grup** menurut waktu sholat.
///
/// Angka tiap ember = berapa banyak **sesi baca grup** yang *dimulai* pada
/// rentang itu (dihitung server dari `startedAt` sesi asli, §3.20.20) — bukan
/// dari `timeRange` papan giliran yang cuma perkiraan urutan (lihat catatan
/// `§3.20.0 RelaySlot`).
///
/// Semua 0 berarti belum ada sesi bertimestamp; pemanggil menampilkan pesan
/// jujur, bukan grafik kosong.
class KhatamPrayerDistribution extends Equatable {
  final int subuh;
  final int dhuha;
  final int dzuhur;
  final int ashar;
  final int maghrib;
  final int isya;

  /// Aktivitas setelah Isya sampai jelang Subuh.
  final int night;

  /// Total detik baca kolektif (kelima jendela + `night`) — dikirim server
  /// (§3.20.14 `totalSeconds`). `0` bila server belum mengirim.
  final int totalSeconds;

  /// Label jendela dengan durasi terbanyak, dikirim server (§3.20.14
  /// `primeTimeWindow`, mis. `"subuh"`). String kosong bila belum ada.
  final String primeTimeWindow;

  const KhatamPrayerDistribution({
    this.subuh = 0,
    this.dhuha = 0,
    this.dzuhur = 0,
    this.ashar = 0,
    this.maghrib = 0,
    this.isya = 0,
    this.night = 0,
    this.totalSeconds = 0,
    this.primeTimeWindow = '',
  });

  /// Total sesi yang tercatat (penyebut untuk persentase).
  int get total => subuh + dhuha + dzuhur + ashar + maghrib + isya + night;

  /// `true` bila belum ada satu pun sesi bertimestamp.
  bool get isEmpty => total == 0;

  /// Ember dengan sesi terbanyak, atau `null` bila kosong.
  ({String label, int count})? get peak {
    if (isEmpty) return null;
    final entries = <({String label, int count})>[
      (label: 'Subuh', count: subuh),
      (label: 'Dhuha', count: dhuha),
      (label: 'Dzuhur', count: dzuhur),
      (label: 'Ashar', count: ashar),
      (label: 'Maghrib', count: maghrib),
      (label: 'Isya', count: isya),
      (label: 'Malam', count: night),
    ];
    var best = entries.first;
    for (final e in entries) {
      if (e.count > best.count) best = e;
    }
    return best;
  }

  /// Persentase 0–100 (dibulatkan ke bawah) untuk ember [count].
  int percentOf(int count) => total == 0 ? 0 : (count * 100 / total).floor();

  @override
  List<Object?> get props => [
    subuh,
    dhuha,
    dzuhur,
    ashar,
    maghrib,
    isya,
    night,
    totalSeconds,
    primeTimeWindow,
  ];
}

/// Status satu hari pada kalender konsistensi grup (§3.20.0 `CalendarDay`).
enum KhatamCalendarDayStatus {
  completed,
  today,
  missed,
  upcoming;

  /// Memetakan nilai `status` wire ke enum. Nilai tak dikenal / absen jatuh ke
  /// [upcoming] — sel yang belum terjadi.
  static KhatamCalendarDayStatus fromWire(String? value) {
    switch (value) {
      case 'completed':
        return KhatamCalendarDayStatus.completed;
      case 'today':
        return KhatamCalendarDayStatus.today;
      case 'missed':
        return KhatamCalendarDayStatus.missed;
      case 'upcoming':
      default:
        return KhatamCalendarDayStatus.upcoming;
    }
  }
}

/// Satu hari pada kalender konsistensi grup (§3.20.0 `CalendarDay`).
class KhatamCalendarDay extends Equatable {
  final DateTime date;

  /// Tanggal dalam bulan (1–31).
  final int dayNumber;

  final KhatamCalendarDayStatus status;

  /// Menit baca kolektif pada hari itu (0 bila sepi).
  final int durationMinutes;

  const KhatamCalendarDay({
    required this.date,
    required this.dayNumber,
    required this.status,
    required this.durationMinutes,
  });

  /// `true` bila hari ini punya sesi baca (> 0 menit).
  bool get isActive => durationMinutes > 0;

  @override
  List<Object?> get props => [date, dayNumber, status, durationMinutes];
}

/// Kalender konsistensi bulanan grup (§3.20.0 `GroupCalendar`, §3.20.14).
class KhatamGroupCalendar extends Equatable {
  /// Bulan (1–12).
  final int month;

  /// Tahun.
  final int year;

  /// Label bulan siap tampil, mis. "Oktober 2026".
  final String monthLabel;

  /// Total menit baca kolektif pada bulan itu.
  final int totalDurationMinutes;

  /// Jumlah hari dengan sesi baca > 0.
  final int activeDays;

  /// Hari-hari dalam bulan itu (urut tanggal).
  final List<KhatamCalendarDay> days;

  const KhatamGroupCalendar({
    required this.month,
    required this.year,
    required this.monthLabel,
    required this.totalDurationMinutes,
    required this.activeDays,
    required this.days,
  });

  /// `true` bila server tak mengirim satu pun hari (belum ada data).
  bool get isEmpty => days.isEmpty;

  @override
  List<Object?> get props => [
    month,
    year,
    monthLabel,
    totalDurationMinutes,
    activeDays,
    days,
  ];
}

/// Data analitik satu grup (dummy).
///
/// Seluruh angka di sini bersifat **kolektif atau pribadi-tanpa-banding**:
/// tak ada peringkat, tak ada daftar penunggak, dan angka anggota tanpa
/// consent tetap `null` (`docs/khatam-group-ui.md` §2).
class KhatamGroupAnalytics extends Equatable {
  /// Seri progres kolektif harian, urut waktu (mis. 14–30 titik terakhir).
  final List<KhatamProgressPoint> progress;

  /// Sebaran status porsi saat ini.
  final KhatamSlotBreakdown slots;

  /// Kontribusi tiap anggota, **tanpa urutan berarti** (bukan peringkat).
  final List<KhatamMemberContribution> contributions;

  /// Rincian per anggota: kontribusi + daftar bacaan yang dipegangnya.
  /// Urutannya **setara** (mengikuti roster), bukan peringkat.
  final List<KhatamMemberDetail> memberDetails;

  /// Rentetan hari grup punya kegiatan (satu porsi tuntas), saat ini.
  final int currentStreak;

  /// Rentetan terpanjang sepanjang riwayat grup.
  final int longestStreak;

  /// Rata-rata porsi tuntas per hari, dibulatkan satu desimal.
  final double averagePortionsPerDay;

  /// Rentang tanggal yang dicakup analitik ini (untuk label di hero).
  final DateTime rangeStart;
  final DateTime rangeEnd;

  /// Batang aktivitas mingguan: durasi & halaman pribadi vs grup.
  final List<GroupWeeklyActivityBar> weeklyActivity;

  /// Sebaran jam sesi baca grup menurut waktu sholat (dari `startedAt` sesi).
  final KhatamPrayerDistribution prayerDistribution;

  /// Kalender konsistensi bulanan (§3.20.14). `null` bila server belum
  /// mengirim (payload lama) — klien jatuh ke kalender turunan dari `progress`.
  final KhatamGroupCalendar? calendar;

  const KhatamGroupAnalytics({
    required this.progress,
    required this.slots,
    required this.contributions,
    required this.memberDetails,
    required this.currentStreak,
    required this.longestStreak,
    required this.averagePortionsPerDay,
    required this.rangeStart,
    required this.rangeEnd,
    this.weeklyActivity = const [],
    this.prayerDistribution = const KhatamPrayerDistribution(),
    this.calendar,
  });

  /// Progres kolektif terkini (titik terakhir), atau 0 bila seri kosong.
  int get latestPercent => progress.isEmpty ? 0 : progress.last.percent;

  /// Jumlah hari yang punya kegiatan (progres > 0) pada rentang ini.
  int get activeDayCount => progress.where((p) => p.percent > 0).length;

  /// Seri **penyelesaian harian**: untuk tiap tanggal yang punya bacaan,
  /// persentase bacaan tuntas pada hari itu saja (0–100), urut menaik.
  ///
  /// Diturunkan dari [KhatamReadingDetail] seluruh anggota — satu-satunya sumber
  /// "apa yang terjadi hari itu". Tanggal yang sama sekali tak punya bacaan
  /// **tidak** dimunculkan (bukan `0`), supaya garis di grafik hanya
  /// menghubungkan hari-hari yang benar-benar ada aktivitas. Anggota tanpa
  /// consent memang membawa [KhatamMemberDetail.readings] kosong, jadi mereka
  /// tak pernah mengotori seri ini.
  List<KhatamDailyCompletion> get dailyCompletion {
    final totals = <DateTime, int>{};
    final done = <DateTime, int>{};

    for (final detail in memberDetails) {
      for (final reading in detail.readings) {
        // Normalisasi ke tengah malam: `date` bisa membawa jam/timezone, dan
        // dua bacaan di hari yang sama wajib jatuh ke satu ember.
        final day = DateTime(
          reading.date.year,
          reading.date.month,
          reading.date.day,
        );
        totals[day] = (totals[day] ?? 0) + 1;
        if (reading.isDone) done[day] = (done[day] ?? 0) + 1;
      }
    }

    final days = totals.keys.toList()..sort();
    return [
      for (final day in days)
        KhatamDailyCompletion(
          date: day,
          // Pembulatan ke bawah: 2/3 → 66% lebih jujur daripada 67%.
          percent: ((done[day] ?? 0) * 100 / totals[day]!).floor(),
        ),
    ];
  }

  /// Perubahan persen dibanding titik awal rentang. Bisa negatif.
  int get deltaPercent =>
      progress.isEmpty ? 0 : progress.last.percent - progress.first.percent;

  /// Total ayat tuntas dibaca **seluruh anggota** (jumlah lintas [memberDetails]).
  ///
  /// Menghitung hanya bacaan berstatus tuntas; anggota tanpa consent memang
  /// membawa `versesRead` 0, jadi tak ada angka yang dikarang untuk mereka.
  int get totalVersesRead =>
      memberDetails.fold<int>(0, (sum, d) => sum + d.versesRead);

  /// Nomor surah yang tersentuh bacaan mana pun (urut menaik, unik).
  ///
  /// Dipakai ikhtisar "surah yang dibaca bersama" — fakta kolektif, bukan
  /// pencapaian individu.
  List<int> get surahsTouched {
    final set = <int>{};
    for (final detail in memberDetails) {
      for (final reading in detail.readings) {
        final s = reading.start?.surah;
        if (s != null) set.add(s);
        final e = reading.end?.surah;
        // Rentang yang menyeberang surah (mis. Al-Baqarah → Ali Imran) menandai
        // kedua ujungnya, karena keduanya benar-benar dibaca.
        if (e != null && e != s) set.add(e);
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  /// Irama **menit membaca grup** per minggu (Senin–Minggu), urut menaik.
  ///
  /// Diturunkan dari [weeklyActivity] — sumber yang sama dengan grafik personal
  /// di panel kanan — memakai [GroupWeeklyActivityBar.groupDurationMinutes]
  /// (menit **grup**, bukan pribadi). Tiap minggu selalu berisi 7 hari penuh
  /// (hari tanpa data = 0) supaya batang Senin–Minggu sejajar saat dinavigasi.
  ///
  /// Mengembalikan daftar kosong bila [weeklyActivity] kosong; pemanggil
  /// menampilkan pesan jujur, bukan grafik kosong.
  ///
  /// Catatan: saat ini sumbernya `weeklyActivity` (yang di API umumnya hanya
  /// berisi minggu terkini). Struktur mingguan ini sengaja disiapkan agar saat
  /// API menyediakan menit per hari untuk rentang penuh, tinggal mengisi map
  /// [minutesByDay] tanpa mengubah tampilan.
  List<KhatamWeeklyMinutes> get activityMinutesWeeks {
    if (weeklyActivity.isEmpty) return const [];

    // Menit grup per hari (dinormalisasi ke tengah malam).
    final minutesByDay = <DateTime, int>{};
    for (final bar in weeklyActivity) {
      final day = DateTime(bar.date.year, bar.date.month, bar.date.day);
      minutesByDay[day] =
          (minutesByDay[day] ?? 0) + bar.groupDurationMinutes;
    }

    DateTime midnight(DateTime d) => DateTime(d.year, d.month, d.day);
    // Senin sebagai awal minggu (DateTime.weekday: Senin = 1).
    DateTime startOfWeek(DateTime d) {
      final m = midnight(d);
      return m.subtract(Duration(days: m.weekday - 1));
    }

    final days = minutesByDay.keys.toList()..sort();
    final first = startOfWeek(days.first);
    final last = startOfWeek(days.last);

    final weeks = <KhatamWeeklyMinutes>[];
    var cursor = first;
    while (!cursor.isAfter(last)) {
      final week = [
        for (var i = 0; i < 7; i++)
          KhatamDailyMinutes(
            date: cursor.add(Duration(days: i)),
            groupMinutes: minutesByDay[cursor.add(Duration(days: i))] ?? 0,
          ),
      ];
      weeks.add(KhatamWeeklyMinutes(start: cursor, days: week));
      cursor = cursor.add(const Duration(days: 7));
    }
    return weeks;
  }

  @override
  List<Object?> get props => [
    progress,
    slots,
    contributions,
    memberDetails,
    currentStreak,
    longestStreak,
    averagePortionsPerDay,
    rangeStart,
    rangeEnd,
    weeklyActivity,
    prayerDistribution,
    calendar,
  ];
}

/// Status satu bacaan anggota di daftar detail — diturunkan dari
/// [KhatamRelaySlot], jadi istilahnya konsisten dengan papan giliran.
enum KhatamReadingStatus {
  done('Selesai'),
  taken('Diambil'),
  scheduled('Terjadwal'),
  missed('Terlewat'),
  open('Terbuka');

  const KhatamReadingStatus(this.label);

  final String label;

  /// Memetakan nilai `status` wire (§3.20.0 `MemberReading`) ke enum. Nilai tak
  /// dikenal jatuh ke [KhatamReadingStatus.scheduled].
  static KhatamReadingStatus fromWire(String? value) {
    switch (value) {
      case 'done':
        return KhatamReadingStatus.done;
      case 'taken':
        return KhatamReadingStatus.taken;
      case 'missed':
        return KhatamReadingStatus.missed;
      case 'open':
        return KhatamReadingStatus.open;
      case 'scheduled':
      default:
        return KhatamReadingStatus.scheduled;
    }
  }

  String get wireValue => name;
}

/// Satu bacaan (porsi) milik seorang anggota — "apa yang dibaca siapa".
///
/// Ini unit paling rinci pada analitik: rentang ayat, halaman, juz, jumlah ayat,
/// status, dan kapan. Ditampilkan per anggota supaya pengguna bisa menelusuri
/// kontribusi tiap orang sampai ke surah & ayatnya.
class KhatamReadingDetail extends Equatable {
  final String id;

  /// Rentang ayat siap tampil, mis. "Al-Baqarah 21 – 40".
  final String verseRange;

  /// Posisi awal bacaan terstruktur; `null` bila tak tersedia (data lama).
  final Position? start;

  /// Posisi akhir bacaan terstruktur; `null` mengikuti aturan [start].
  final Position? end;

  /// Jumlah ayat pada porsi ini, bila diketahui.
  final int? verseCount;

  final KhatamReadingStatus status;
  final DateTime date;

  /// Slot jam, mis. "05:00 – 14:00". Boleh kosong untuk mode Bersama.
  final String timeRange;

  const KhatamReadingDetail({
    required this.id,
    required this.verseRange,
    required this.status,
    required this.date,
    this.start,
    this.end,
    this.verseCount,
    this.timeRange = '',
  });

  bool get isDone => status == KhatamReadingStatus.done;

  /// Juz posisi awal, bila diketahui — kenyamanan untuk kartu.
  int? get juz => start?.juz;

  /// Halaman posisi awal, bila diketahui — kenyamanan untuk kartu.
  int? get page => start?.page;

  @override
  List<Object?> get props => [
    id,
    verseRange,
    start,
    end,
    verseCount,
    status,
    date,
    timeRange,
  ];
}

/// Rincian lengkap satu anggota: kontribusi + daftar bacaan yang dipegangnya.
///
/// Tunduk pada consent: anggota tanpa consent membawa [readings] **kosong** dan
/// [isHidden] `true` — tidak ada satu pun angka atau rentang ayat yang bocor
/// (`docs/khatam-group-ui.md` §2.2).
class KhatamMemberDetail extends Equatable {
  final KhatamGroupMember member;

  /// Bacaan yang dipegang anggota ini, urut waktu. Kosong bila [isHidden].
  final List<KhatamReadingDetail> readings;

  /// Jumlah porsi tuntas anggota ini (0 bila tersembunyi).
  final int portionsDone;

  /// Jumlah porsi yang pernah diambil anggota ini (0 bila tersembunyi).
  final int portionsTaken;

  /// Total ayat yang dituntaskan anggota ini (0 bila tersembunyi).
  final int versesRead;

  const KhatamMemberDetail({
    required this.member,
    required this.readings,
    required this.portionsDone,
    required this.portionsTaken,
    required this.versesRead,
  });

  /// `true` bila rincian anggota ini harus tampil "Tersembunyi".
  ///
  /// Host ([viewerIsHost] `true`) melihat semuanya, dan **diri sendiri** selalu
  /// terlihat — consent hanya menyembunyikan progres dari orang lain.
  bool isHidden({bool viewerIsHost = false}) =>
      !member.isMe && !viewerIsHost && !member.hasConsent;

  /// Bacaan tuntas saja — dipakai ringkas dan tak pernah bocor bila tersembunyi.
  List<KhatamReadingDetail> get doneReadings =>
      readings.where((r) => r.isDone).toList();

  @override
  List<Object?> get props => [
    member,
    readings,
    portionsDone,
    portionsTaken,
    versesRead,
  ];
}

/// Rincian bacaan satu anggota (`GET /groups/{id}/analytics/relay/{userId}`).
///
/// Serupa bentuknya dengan [KhatamMemberDetail] — anggota + daftar bacaan +
/// angka kontribusi — tetapi dipanggil terpisah saat kartu anggota di-tap di
/// layar Analitik (§3.20.14). Endpoint ini merinci porsi **satu** anggota,
/// bukan seluruh papan.
class KhatamMemberRelayAnalytics extends Equatable {
  final KhatamGroupMember member;

  /// Porsi yang dipegang anggota itu, urut jadwal. Kosong bila tersembunyi.
  final List<KhatamReadingDetail> readings;

  /// Jumlah porsi `done` miliknya (0 bila tersembunyi).
  final int portionsDone;

  /// Total porsi yang pernah/sedang dipegangnya (0 bila tersembunyi).
  final int portionsTaken;

  /// Jumlah ayat yang dibaca (0 bila tersembunyi).
  final int versesRead;

  const KhatamMemberRelayAnalytics({
    required this.member,
    required this.readings,
    required this.portionsDone,
    required this.portionsTaken,
    required this.versesRead,
  });

  /// `true` bila rincian harus tampil "Tersembunyi" bagi penonton ini.
  ///
  /// Gerbang consent sama dengan analitik grup: host & diri sendiri melihat
  /// angka apa adanya; anggota biasa melihat kosong bila target tanpa consent.
  bool isHidden({bool viewerIsHost = false}) =>
      !member.isMe && !viewerIsHost && !member.hasConsent;

  @override
  List<Object?> get props => [
    member,
    readings,
    portionsDone,
    portionsTaken,
    versesRead,
  ];
}

/// Menit membaca **grup** pada satu hari — satu batang pada pola mingguan.
class KhatamDailyMinutes extends Equatable {
  final DateTime date;

  /// Menit membaca grup pada hari itu (boleh 0 untuk hari sepi).
  final int groupMinutes;

  const KhatamDailyMinutes({required this.date, required this.groupMinutes});

  @override
  List<Object?> get props => [date, groupMinutes];
}

/// Satu minggu irama menit grup (Senin–Minggu) — satu "halaman" pada pola.
///
/// Selalu memuat tepat 7 [days]; hari di luar data diberi 0 agar batang tetap
/// sejajar saat berpindah minggu lewat panah.
class KhatamWeeklyMinutes extends Equatable {
  /// Senin awal minggu ini (tengah malam).
  final DateTime start;

  /// Tujuh hari, Senin→Minggu.
  final List<KhatamDailyMinutes> days;

  const KhatamWeeklyMinutes({required this.start, required this.days});

  /// Total menit grup pada minggu ini.
  int get totalMinutes =>
      days.fold<int>(0, (sum, d) => sum + d.groupMinutes);

  /// Jumlah hari (0–7) yang ada menit membaca (> 0).
  int get activeDays => days.where((d) => d.groupMinutes > 0).length;

  @override
  List<Object?> get props => [start, days];
}
