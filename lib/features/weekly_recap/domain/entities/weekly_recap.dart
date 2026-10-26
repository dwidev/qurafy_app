import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
import '../../../quran/domain/entities/position.dart';

/// Status satu hari pada rekap mingguan (contract §8.3).
///
/// `incomplete` diperiksa **per scope**: hari yang punya aktivitas tetapi ada
/// scope di bawah ambang (30 detik) — mis. hanya 25 detik personal padahal
/// sudah ikut grup — tidak boleh tampil sebagai `completed`.
enum WeeklyDayStatus { completed, incomplete, paused, missed, today, upcoming }

WeeklyDayStatus weeklyDayStatusFromJson(String? value) {
  return switch (value) {
    'completed' => WeeklyDayStatus.completed,
    'incomplete' => WeeklyDayStatus.incomplete,
    'paused' => WeeklyDayStatus.paused,
    'today' => WeeklyDayStatus.today,
    'upcoming' => WeeklyDayStatus.upcoming,
    _ => WeeklyDayStatus.missed,
  };
}

/// Position of a reading boundary for weekly recap.
///
/// Memakai model `Position` seragam (`docs/api-contract.md` §3.1 dan §8.3):
/// keenam field (`page`, `surah`, `verse`, `juz`, `surahNameId`,
/// `surahNameArabic`) wajib hadir di wire. Objek `startPosition`/
/// `endPosition` secara keseluruhan boleh `null` bila tidak ada sesi
/// (lihat catatan §8.3), tetapi saat ada, field-field di dalamnya tidak
/// nullable.
typedef WeeklyRecapPosition = Position;

/// Reflection note attached to a day's schedule.
/// BE note: weekly recap returns per-day `reflection` when available:
/// `{ feelingEmoji, feelingLabel, encryptedContent, encryptionIv }` — lihat
/// `docs/api-contract.md` §8.3. `feelingEmoji`/`feelingLabel` adalah mood
/// plaintext; badan note E2E-encrypted, jadi klien mendekripsinya di
/// [GetWeeklyRecapUseCase] dan mengisi [note].
class WeeklyDayReflection extends Equatable {
  final String feelingEmoji;
  final String feelingLabel;
  final String? notePreview;
  final String? encryptedContent;
  final String? encryptionIv;

  /// Hasil dekripsi lokal dari [encryptedContent] + [encryptionIv].
  /// Diisi di use case (bukan UI); null bila tidak ada body atau gagal.
  final String? note;

  const WeeklyDayReflection({
    required this.feelingEmoji,
    required this.feelingLabel,
    this.notePreview,
    this.encryptedContent,
    this.encryptionIv,
    this.note,
  });

  bool get hasNote => note != null && note!.trim().isNotEmpty;

  WeeklyDayReflection copyWith({String? note}) {
    return WeeklyDayReflection(
      feelingEmoji: feelingEmoji,
      feelingLabel: feelingLabel,
      notePreview: notePreview,
      encryptedContent: encryptedContent,
      encryptionIv: encryptionIv,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
    feelingEmoji,
    feelingLabel,
    notePreview,
    encryptedContent,
    encryptionIv,
    note,
  ];
}

String _verseRangeLabel(WeeklyRecapPosition? start, WeeklyRecapPosition? end) {
  if (start == null || end == null) return '';
  final startName = start.surahNameId;
  final endName = end.surahNameId;
  final startVerse = start.verse;
  final endVerse = end.verse;
  if (startName == endName) {
    return '$startName $startVerse → $endVerse';
  }
  return '$startName $startVerse → $endName $endVerse';
}

/// Scope sebuah jadwal/sesi pada rekap: bacaan **personal** atau **Khatam
/// Bareng**.
///
/// Server selalu mengirim `scope` (§8.3), jadi klien tidak perlu menebak jenis
/// sesi dari ada/tidaknya field lain.
enum WeeklyRecapScope { personal, group }

WeeklyRecapScope weeklyRecapScopeFromJson(String? value) {
  return value == 'group' ? WeeklyRecapScope.group : WeeklyRecapScope.personal;
}

/// One reading session inside a day of the weekly recap.
/// BE note: optional per-day `sessions[]` in `dailyBreakdown` —
/// `{ sessionId, scope, startedAt, endedAt, duration, startPosition,
/// endPosition }`.
///
/// `duration` boleh hilang (`omitempty`) pada sesi yang durasinya tidak
/// tercatat; dalam hal itu nilainya [ReadingDuration.zero].
class WeeklyDaySession extends Equatable {
  /// Id sesi di server. Dipakai sebagai identitas stabil saat daftar dirender.
  final String? sessionId;
  final WeeklyRecapScope scope;
  final String startedAt;
  final String endedAt;
  final ReadingDuration duration;
  final WeeklyRecapPosition? startPosition;
  final WeeklyRecapPosition? endPosition;

  const WeeklyDaySession({
    this.sessionId,
    this.scope = WeeklyRecapScope.personal,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    this.startPosition,
    this.endPosition,
  });

  /// Menit untuk ditampilkan. Server sudah membulatkan; klien hanya meneruskan.
  int get durationMinutes => duration.minutes;

  /// Formats `HH:mm – HH:mm`; accepts raw `HH:mm` or ISO timestamps.
  String get timeRange {
    String fmt(String raw) {
      if (raw.isEmpty) return '';
      final dt = DateTime.tryParse(raw);
      if (dt == null) return raw;
      final local = dt.toLocal();
      return '${local.hour.toString().padLeft(2, '0')}'
          ':${local.minute.toString().padLeft(2, '0')}';
    }

    final start = fmt(startedAt);
    final end = fmt(endedAt);
    if (start.isEmpty && end.isEmpty) return '';
    return '$start – $end';
  }

  String get positionLabel => _verseRangeLabel(startPosition, endPosition);

  @override
  List<Object?> get props => [
    sessionId,
    scope,
    startedAt,
    endedAt,
    duration,
    startPosition,
    endPosition,
  ];
}

/// Satu **jadwal** pada sebuah hari rekap (`schedules[]` di contract §8.3).
///
/// Satu hari bisa punya beberapa jadwal: bacaan personal pada plan khatam
/// pribadi **dan** porsi Khatam Bareng. Semua sesi pada jadwal yang sama
/// digabung menjadi satu entri — dua sesi personal pada plan day yang sama
/// menjadi satu entri dengan [sessionCount] `2` dan [duration] hasil
/// penjumlahan.
///
/// Identitas plan sengaja berada di sini, bukan di level hari: hari yang
/// memuat personal dan grup tidak boleh meminjam judul plan personal untuk
/// aktivitas grup.
class WeeklyDaySchedule extends Equatable {
  final WeeklyRecapScope scope;

  /// Nama plan untuk entri personal, nama **grup** untuk entri grup
  /// (porsi estafet tidak punya plan personal). `omitempty`.
  final String? planName;

  /// Nomor hari jadwal ini di dalam plan-nya, dan total hari plan itu.
  /// `omitempty` — entri grup memakai nomor hari porsi estafetnya.
  final int? dayNumber;
  final int? totalDays;

  /// Nama surah versi Indonesia dan Arab untuk jadwal ini.
  final String? surahNameId;
  final String? surahNameArabic;

  /// Rentang yang **dijadwalkan** untuk jadwal ini.
  ///
  /// Berbeda dari [WeeklyDaySession.startPosition]/[endPosition] yang
  /// mencatat rentang **aktual** sesi.
  final WeeklyRecapPosition? startPosition;
  final WeeklyRecapPosition? endPosition;

  /// Total durasi & halaman jadwal ini (jumlah seluruh sesinya).
  final ReadingDuration duration;
  final int pagesRead;
  final int sessionCount;

  /// Refleksi milik bacaan personal ini. Entri grup **tidak pernah** membawa
  /// refleksi (contract §8.3), karena refleksi tersimpan per schedule personal.
  final WeeklyDayReflection? reflection;

  final List<WeeklyDaySession> sessions;

  const WeeklyDaySchedule({
    required this.scope,
    this.planName,
    this.dayNumber,
    this.totalDays,
    this.surahNameId,
    this.surahNameArabic,
    this.startPosition,
    this.endPosition,
    this.duration = ReadingDuration.zero,
    this.pagesRead = 0,
    this.sessionCount = 0,
    this.reflection,
    this.sessions = const [],
  });

  bool get isGroup => scope == WeeklyRecapScope.group;

  bool get hasReflection => reflection != null;

  bool get hasSessions => sessions.isNotEmpty;

  /// Apakah jadwal ini layak dirender.
  ///
  /// Blok dengan menit **dan** halaman nol tidak berguna di layar: barisnya
  /// hanya akan berbunyi "0 menit · 0 halaman". Menyembunyikannya membuat hari
  /// yang cuma dibaca lewat satu scope tampil ringkas.
  ///
  /// Patokannya bukan `minutes > 0` saja: contract §8.3 mencatat sesi dengan
  /// `pagesRead > 0` tetapi `seconds == 0` (timer tidak tercatat) — bacaan
  /// seperti itu nyata, dan menilai dari menit akan menghapusnya dari layar.
  /// Karena itu halaman dan jumlah sesi ikut dihitung.
  bool get isVisible =>
      duration.minutes > 0 ||
      pagesRead > 0 ||
      sessionCount > 0 ||
      sessions.isNotEmpty;

  /// Label progres hari ("Hari 1 dari 30"), kosong bila salah satu bagian
  /// tidak dikirim server.
  String get dayProgressLabel {
    final number = dayNumber;
    final total = totalDays;
    if (number == null || total == null) return '';
    return 'Hari $number dari $total';
  }

  /// Rentang jadwal dalam bentuk "Al-Ma'idah 1 → 40", atau nama surah saja
  /// bila posisinya tidak lengkap.
  String get formattedVerseRange {
    final label = _verseRangeLabel(startPosition, endPosition);
    if (label.isNotEmpty) return label;
    final name = surahNameId?.trim() ?? '';
    return name;
  }

  String get formattedArabicRange {
    final start = startPosition;
    final end = endPosition;
    if (start != null && end != null) {
      if (start.surahNameArabic == end.surahNameArabic) {
        return start.surahNameArabic;
      }
      return '${start.surahNameArabic} → ${end.surahNameArabic}';
    }
    return surahNameArabic?.trim() ?? '';
  }

  WeeklyDaySchedule copyWith({WeeklyDayReflection? reflection}) {
    return WeeklyDaySchedule(
      scope: scope,
      planName: planName,
      dayNumber: dayNumber,
      totalDays: totalDays,
      surahNameId: surahNameId,
      surahNameArabic: surahNameArabic,
      startPosition: startPosition,
      endPosition: endPosition,
      duration: duration,
      pagesRead: pagesRead,
      sessionCount: sessionCount,
      reflection: reflection ?? this.reflection,
      sessions: sessions,
    );
  }

  @override
  List<Object?> get props => [
    scope,
    planName,
    dayNumber,
    totalDays,
    surahNameId,
    surahNameArabic,
    startPosition,
    endPosition,
    duration,
    pagesRead,
    sessionCount,
    reflection,
    sessions,
  ];
}

class WeeklyDayBreakdown extends Equatable {
  final String date;
  final String dayName;
  final WeeklyDayStatus status;

  /// Durasi baca hari itu dari server (`duration` di contract §8.3).
  ///
  /// Seluruh satuan sudah dihitung backend; klien tidak membulatkan ulang.
  /// Hari tanpa bacaan tetap mengirim objek berisi nol, sehingga UI dapat
  /// merender "belum ada bacaan" tanpa menebak.
  /// Menit & halaman **personal** hari itu (`duration`, `pagesRead`).
  final ReadingDuration duration;

  /// Menit & halaman **Khatam Bareng** hari itu (`groupDuration`,
  /// `groupPagesRead`). Bernilai nol bila hari itu tanpa bacaan grup.
  ///
  /// Dipisah dari [duration]/[pagesRead] supaya grafik bisa menggambar dua
  /// segmen bertumpuk dan rincian hari bisa menyebut asal menitnya — persis
  /// bentuk `WeeklyBar` pada analitik (§9).
  final ReadingDuration groupDuration;

  final int pagesRead;
  final int groupPagesRead;
  final bool isTargetMet;

  /// Jadwal-jadwal yang berlaku hari itu (`schedules[]` di contract §8.3).
  ///
  /// Satu entri per jadwal, bukan per sesi: hari yang dibaca personal **dan**
  /// grup menghasilkan dua entri. Kosong bila hari itu tanpa jadwal sama
  /// sekali (`omitempty`).
  ///
  /// Identitas plan/rentang/refleksi berada di dalam entri ini, bukan di level
  /// hari — sebelumnya rekap memakai satu set field flat yang membuat hari
  /// campuran personal+grup meminjam judul plan personal untuk aktivitas grup.
  final List<WeeklyDaySchedule> schedules;

  const WeeklyDayBreakdown({
    required this.date,
    required this.dayName,
    required this.status,
    required this.duration,
    this.groupDuration = ReadingDuration.zero,
    required this.pagesRead,
    this.groupPagesRead = 0,
    required this.isTargetMet,
    this.schedules = const [],
  });

  /// Entri jadwal personal pertama, bila ada.
  WeeklyDaySchedule? get personalSchedule {
    for (final s in schedules) {
      if (!s.isGroup) return s;
    }
    return null;
  }

  /// Entri jadwal grup pertama, bila ada.
  WeeklyDaySchedule? get groupSchedule {
    for (final s in schedules) {
      if (s.isGroup) return s;
    }
    return null;
  }

  bool get hasSchedules => schedules.isNotEmpty;

  /// Jadwal yang perlu ditampilkan — entri kosong ("0 menit · 0 halaman")
  /// dibuang. Lihat [WeeklyDaySchedule.isVisible].
  List<WeeklyDaySchedule> get visibleSchedules =>
      schedules.where((s) => s.isVisible).toList();

  /// Refleksi hari itu ada di entri **personal** (contract §8.3), bukan di
  /// level hari.
  bool get hasReflection => personalSchedule?.hasReflection ?? false;

  /// Seluruh sesi hari itu dari semua jadwal, urut kronologis.
  ///
  /// Dipakai untuk ringkasan "N sesi" dan untuk fallback tampilan bila hari
  /// punya beberapa jadwal sekaligus.
  List<WeeklyDaySession> get allSessions {
    final all = [for (final s in schedules) ...s.sessions];
    all.sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return all;
  }

  bool get hasSessions => schedules.any((s) => s.hasSessions);

  /// Menit baca **personal** hari itu untuk ditampilkan (sudah dibulatkan
  /// server). Rincian hari dan kartu harian memakai angka ini karena target
  /// harian adalah disiplin pribadi.
  int get durationMinutes => duration.minutes;

  /// Menit baca **grup** hari itu, sudah dibulatkan server.
  int get groupMinutes => groupDuration.minutes;

  /// Apakah hari itu punya segmen grup yang perlu digambar/disebut.
  bool get hasGroupReading => groupDuration.isNotEmpty || groupPagesRead > 0;

  /// `true` bila hari itu punya bacaan terukur — personal **atau** grup.
  ///
  /// Memakai `seconds`, bukan `minutes`: bacaan di bawah 30 detik menghasilkan
  /// `minutes: 0` namun tetap aktivitas nyata (contract §8.3). Bacaan grup
  /// juga dihitung: hari yang hanya berisi Khatam Bareng tetap hari aktif,
  /// walau tidak memenuhi target harian pribadi.
  bool get hasReading =>
      duration.isNotEmpty ||
      groupDuration.isNotEmpty ||
      pagesRead > 0 ||
      groupPagesRead > 0;

  WeeklyDayBreakdown copyWith({List<WeeklyDaySchedule>? schedules}) {
    return WeeklyDayBreakdown(
      date: date,
      dayName: dayName,
      status: status,
      duration: duration,
      groupDuration: groupDuration,
      pagesRead: pagesRead,
      groupPagesRead: groupPagesRead,
      isTargetMet: isTargetMet,
      schedules: schedules ?? this.schedules,
    );
  }

  @override
  List<Object?> get props => [
    date,
    dayName,
    status,
    duration,
    groupDuration,
    pagesRead,
    groupPagesRead,
    isTargetMet,
    schedules,
  ];
}

class WeeklyRecap extends Equatable {
  final String weekStart;
  final String weekEnd;
  final String weekLabel;
  final bool isEmpty;

  /// Total durasi baca pekan itu dari server (`totalReading` di contract
  /// §8.3) — **gabungan personal + grup**.
  ///
  /// [ReadingDuration.seconds] dijamin sama dengan jumlah
  /// `dailyBreakdown[].duration.seconds + groupDuration.seconds`; menjumlahkan
  /// `minutes` per hari bisa berbeda <1 menit karena pembulatan.
  final ReadingDuration totalReading;

  /// Total pekan untuk tiap segmen. `totalPersonalReading.seconds +
  /// totalGroupReading.seconds` **selalu sama persis** dengan
  /// [totalReading].seconds, karena backend menjumlah dari detik mentah lalu
  /// membulatkan sekali.
  final ReadingDuration totalPersonalReading;
  final ReadingDuration totalGroupReading;

  /// Halaman gabungan personal + grup.
  final int totalPagesRead;
  final int totalPersonalPages;
  final int totalGroupPages;

  /// Hari dengan **aktivitas apa pun**, termasuk yang belum memenuhi ambang
  /// 30 detik — headline "X hari membaca" mengukur keterlibatan.
  final int activeDays;

  /// Hari berstatus `completed` (semua scope yang beraktivitas memenuhi
  /// ambang). Berbeda dari [targetMetDays] yang mengikuti disiplin personal.
  final int completedDays;
  final int targetMetDays;
  final int missedDays;
  final int pausedDays;
  final List<WeeklyDayBreakdown> dailyBreakdown;

  /// Nama plan yang menandai pekan itu (kontrak §8.3, `omitempty`).
  ///
  /// Plan dengan jumlah hari terbanyak di pekan tersebut; plan yang lebih tua
  /// menang bila jumlahnya sama. Dipakai memberi judul rekap (mis. "Rekap
  /// pekan ini: Khatam Ramadhan #1") tanpa fetch tambahan. `null` / kosong bila
  /// tidak ada jadwal sama sekali di pekan itu.
  ///
  /// [planId] dipertahankan untuk kompatibilitas parser lama, tetapi §8.3
  /// **tidak** lagi mengirim field itu — nilainya `null`.
  final String? planId;
  final String? planName;

  const WeeklyRecap({
    required this.weekStart,
    required this.weekEnd,
    required this.weekLabel,
    required this.isEmpty,
    required this.totalReading,
    this.totalPersonalReading = ReadingDuration.zero,
    this.totalGroupReading = ReadingDuration.zero,
    required this.totalPagesRead,
    this.totalPersonalPages = 0,
    this.totalGroupPages = 0,
    required this.activeDays,
    this.completedDays = 0,
    required this.targetMetDays,
    required this.missedDays,
    required this.pausedDays,
    required this.dailyBreakdown,
    this.planId,
    this.planName,
  });

  int get reflectionsCount =>
      dailyBreakdown.where((d) => d.hasReflection).length;

  /// Apakah pekan itu punya bacaan Khatam Bareng sama sekali.
  ///
  /// Dipakai untuk memutuskan apakah grafik perlu digambar sebagai batang
  /// bertumpuk dan apakah kartu memuat baris "grup". Diakses dari `seconds`
  /// agar pekan yang hanya berisi bacaan grup singkat tetap terdeteksi.
  bool get hasGroupReading =>
      totalGroupReading.isNotEmpty ||
      totalGroupPages > 0 ||
      dailyBreakdown.any((d) => d.hasGroupReading);

  WeeklyRecap copyWith({List<WeeklyDayBreakdown>? dailyBreakdown}) {
    return WeeklyRecap(
      weekStart: weekStart,
      weekEnd: weekEnd,
      weekLabel: weekLabel,
      isEmpty: isEmpty,
      totalReading: totalReading,
      totalPersonalReading: totalPersonalReading,
      totalGroupReading: totalGroupReading,
      totalPagesRead: totalPagesRead,
      totalPersonalPages: totalPersonalPages,
      totalGroupPages: totalGroupPages,
      activeDays: activeDays,
      completedDays: completedDays,
      targetMetDays: targetMetDays,
      missedDays: missedDays,
      pausedDays: pausedDays,
      dailyBreakdown: dailyBreakdown ?? this.dailyBreakdown,
      planId: planId,
      planName: planName,
    );
  }

  /// Posisi awal pekan: posisi jadwal paling awal yang punya rentang.
  ///
  /// Rentang kini hidup di tiap jadwal, bukan di level hari — satu hari bisa
  /// memuat personal dan grup dengan rentang berbeda.
  WeeklyRecapPosition? get weekStartPosition {
    for (final d in dailyBreakdown) {
      for (final s in d.schedules) {
        if (s.startPosition != null) return s.startPosition;
      }
    }
    return null;
  }

  WeeklyRecapPosition? get weekEndPosition {
    for (final d in dailyBreakdown.reversed) {
      for (final s in d.schedules.reversed) {
        if (s.endPosition != null) return s.endPosition;
      }
    }
    return null;
  }

  String get weekSurahRangeLabel {
    final start = weekStartPosition?.surahNameId;
    final end = weekEndPosition?.surahNameId;
    if (start == null || end == null) return '';
    if (start == end) return start;
    return '$start → $end';
  }

  String get weekSurahRangeLabelAr {
    final start = weekStartPosition?.surahNameArabic;
    final end = weekEndPosition?.surahNameArabic;
    if (start == null || end == null) return '';
    if (start == end) return start;
    return '$start → $end';
  }

  @override
  List<Object?> get props => [
    weekStart,
    weekEnd,
    weekLabel,
    isEmpty,
    totalReading,
    totalPersonalReading,
    totalGroupReading,
    totalPagesRead,
    totalPersonalPages,
    totalGroupPages,
    activeDays,
    completedDays,
    targetMetDays,
    missedDays,
    pausedDays,
    dailyBreakdown,
    planId,
    planName,
  ];
}
