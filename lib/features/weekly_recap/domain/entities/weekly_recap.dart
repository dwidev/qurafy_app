import 'package:equatable/equatable.dart';

import '../../../../core/utils/reading_duration.dart';
import '../../../quran/domain/entities/position.dart';

/// Status satu hari pada rekap mingguan (contract §8.3).
///
/// `incomplete` diperiksa **per scope**: hari yang punya aktivitas tetapi ada
/// scope yang belum memenuhi target — mis. personal 5 menit sementara target
/// harian belum tercapai. Perhatikan ambang laporan server: scope dengan total
/// di bawah **60 detik** tidak dianggap punya aktivitas sama sekali dan
/// entrinya tidak dikirim (contract §8.3), jadi scope seperti itu tidak pernah
/// menjadi penyebab `incomplete`.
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
  ///
  /// `omitempty` dan **hanya ada pada entri personal** (contract §8.3): porsi
  /// estafet grup tidak punya nomor hari plan, jadi entri grup tidak pernah
  /// mengirim keduanya. [dayProgressLabel] sudah menegakkan aturan ini.
  final int? dayNumber;
  final int? totalDays;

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

  /// Apakah jadwal ini punya angka bacaan untuk ditampilkan.
  ///
  /// Entri tanpa angka **tetap dirender**: contract §8.3 mengirim entri
  /// personal meski belum ada bacaan agar hari `missed`/`upcoming` tetap
  /// berlabel plan, nomor hari, dan rentang surah. Getter ini dipakai untuk
  /// memutuskan perlu-tidaknya baris angka, bukan untuk menyembunyikan entri.
  bool get isVisible =>
      duration.minutes > 0 ||
      pagesRead > 0 ||
      sessionCount > 0 ||
      sessions.isNotEmpty;

  /// Label progres hari ("Hari 1 dari 30").
  ///
  /// Kosong bila salah satu bagian tidak dikirim. Entri **grup** selalu
  /// kosong: contract §8.3 menyatakan `dayNumber`/`totalDays` hanya milik
  /// entri personal — porsi estafet tidak punya nomor hari plan.
  String get dayProgressLabel {
    if (isGroup) return '';
    final number = dayNumber;
    final total = totalDays;
    if (number == null || total == null) return '';
    return 'Hari $number dari $total';
  }

  /// Rentang jadwal dalam bentuk "Al-Ma'idah 1 → 40".
  ///
  /// Nama surah **hanya** diambil dari `startPosition`/`endPosition`: contract
  /// §8.3 tidak lagi mengirim `surahNameId` di level entri, jadi posisi adalah
  /// satu-satunya sumber. Kosong bila posisi tidak tersedia (mis. entri grup
  /// fallback yang dibangun dari total tanpa baris jadwal).
  String get formattedVerseRange =>
      _verseRangeLabel(startPosition, endPosition);

  String get formattedArabicRange {
    final start = startPosition;
    final end = endPosition;
    if (start == null || end == null) return '';
    if (start.surahNameArabic == end.surahNameArabic) {
      return start.surahNameArabic;
    }
    return '${start.surahNameArabic} → ${end.surahNameArabic}';
  }

  WeeklyDaySchedule copyWith({WeeklyDayReflection? reflection}) {
    return WeeklyDaySchedule(
      scope: scope,
      planName: planName,
      dayNumber: dayNumber,
      totalDays: totalDays,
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
  final bool isTargetMet;

  /// Jadwal-jadwal yang berlaku hari itu (`schedules[]` di contract §8.3).
  ///
  /// Satu entri per jadwal, bukan per sesi: hari yang dibaca personal **dan**
  /// grup menghasilkan dua entri. Kosong bila hari itu tanpa jadwal sama
  /// sekali (`omitempty`) — termasuk hari yang bacaannya di bawah ambang
  /// 60 detik, karena scope seperti itu gugur di server.
  ///
  /// **Ini satu-satunya sumber angka per hari.** Contract §8.3 menghapus
  /// `duration`, `groupDuration`, `pagesRead`, dan `groupPagesRead` dari level
  /// hari supaya angka tidak terhitung dua kali; semua angka harian di kelas
  /// ini adalah getter turunan dari [schedules].
  final List<WeeklyDaySchedule> schedules;

  const WeeklyDayBreakdown({
    required this.date,
    required this.dayName,
    required this.status,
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

  /// Seluruh jadwal hari itu, termasuk entri tanpa bacaan.
  ///
  /// Entri tanpa bacaan tetap dirender: contract §8.3 menyatakan entri personal
  /// dikirim **meski belum ada bacaan** justru agar app dapat melabeli hari
  /// `missed`/`upcoming` dengan nama plan, nomor hari, dan rentang surah.
  /// Menyaringnya akan menghilangkan konteks itu.
  List<WeeklyDaySchedule> get visibleSchedules => schedules;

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

  /// Durasi per scope, dijumlah dari `schedules[]`.
  ///
  /// Dijumlah di level `seconds` lalu dibulatkan sekali, mengikuti aturan
  /// contract §8.3: `minutes` dan `hours` diturunkan dari `seconds`, bukan
  /// dijumlah per entri yang sudah dibulatkan.
  ReadingDuration _durationForScope({required bool group}) {
    var seconds = 0;
    for (final s in schedules) {
      if (s.isGroup == group) seconds += s.duration.seconds;
    }
    return ReadingDuration.fromSeconds(seconds);
  }

  /// Menit baca **personal** hari itu, dijumlah dari entri `scope: personal`.
  int get durationMinutes => _durationForScope(group: false).minutes;

  /// Menit baca **grup** hari itu, dijumlah dari entri `scope: group`.
  int get groupMinutes => _durationForScope(group: true).minutes;

  /// Durasi personal hari itu (dijumlah dari `schedules[]`).
  ReadingDuration get duration => _durationForScope(group: false);

  /// Durasi grup hari itu (dijumlah dari `schedules[]`).
  ReadingDuration get groupDuration => _durationForScope(group: true);

  /// Halaman personal hari itu.
  int get pagesRead {
    var total = 0;
    for (final s in schedules) {
      if (!s.isGroup) total += s.pagesRead;
    }
    return total;
  }

  /// Halaman grup hari itu.
  int get groupPagesRead {
    var total = 0;
    for (final s in schedules) {
      if (s.isGroup) total += s.pagesRead;
    }
    return total;
  }

  /// Apakah hari itu punya segmen grup yang perlu digambar/disebut.
  bool get hasGroupReading => schedules.any((s) => s.isGroup);

  /// Total menit hari itu — personal **dan** grup.
  ///
  /// Dipakai ringkasan yang menyebut satu angka untuk seluruh hari (mis. header
  /// kartu harian). Memakai [durationMinutes] saja akan menampilkan `0` pada
  /// hari yang hanya dibaca lewat Khatam Bareng.
  int get totalMinutes => durationMinutes + groupMinutes;

  /// Total halaman hari itu — personal **dan** grup. Lihat [totalMinutes].
  int get totalPages => pagesRead + groupPagesRead;

  /// `true` bila hari itu punya bacaan terukur — personal **atau** grup.
  ///
  /// Cukup memeriksa keberadaan entri: contract §8.3 menerapkan ambang
  /// `seconds >= 60` **di server**, sehingga scope di bawah satu menit sudah
  /// gugur sebelum sampai ke klien. Tidak perlu menakar ulang ambang di sini.
  bool get hasReading => schedules.any((s) => s.isVisible);

  WeeklyDayBreakdown copyWith({List<WeeklyDaySchedule>? schedules}) {
    return WeeklyDayBreakdown(
      date: date,
      dayName: dayName,
      status: status,
      isTargetMet: isTargetMet,
      schedules: schedules ?? this.schedules,
    );
  }

  @override
  List<Object?> get props => [date, dayName, status, isTargetMet, schedules];
}

class WeeklyRecap extends Equatable {
  final String weekStart;
  final String weekEnd;
  final String weekLabel;
  final bool isEmpty;

  /// Total durasi baca pekan itu dari server (`totalReading` di contract
  /// §8.3) — **gabungan personal + grup**.
  ///
  /// [ReadingDuration.seconds] dijamin sama dengan jumlah **seluruh**
  /// `dailyBreakdown[].schedules[].duration.seconds` di pekan itu (contract
  /// §8.3). Menjumlahkan `minutes` per entri bisa berbeda <1 menit karena
  /// pembulatan, jadi penjumlahan yang butuh presisi memakai `seconds`.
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

  /// Hari yang punya bacaan **yang lolos ambang** 60 detik per scope.
  ///
  /// Hari yang seluruhnya di bawah satu menit tidak menaikkan angka ini, tidak
  /// mengubah `status`, dan tidak masuk total pekan — perilakunya sama dengan
  /// hari tanpa bacaan sama sekali (contract §8.3).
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
    planName,
  ];
}
