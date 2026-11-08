import 'package:equatable/equatable.dart';

import '../../../../core/data/quran_data.dart';
import 'calendar_day.dart';
import 'relay_slot_member.dart';
import 'relay_slot_session_summary.dart';
import '../../../quran/domain/entities/position.dart';

/// Status satu porsi relay di papan giliran.
///
/// `missed` sengaja netral — bukan "gagal", bukan "kamu lalai"
/// (`docs/khatam-group-ui.md` §7). Tidak ada visual alarm/merah untuknya.
///
/// Status persisted hanya empat ini; keadaan "terbuka untuk diambil" dikirim
/// terpisah lewat [KhatamRelaySlot.isOpenForRelay], bukan sebagai status
/// (`docs/api-contract.md` §3.20.0).
enum RelayStatus {
  scheduled('Terjadwal'),
  taken('Diambil'),
  done('Selesai'),
  missed('Terlewat');

  const RelayStatus(this.label);

  final String label;

  /// Memetakan nilai `status` wire (§3.20) ke enum. Nilai tak dikenal jatuh ke
  /// [RelayStatus.scheduled] agar satu nilai baru tak menjatuhkan papan.
  static RelayStatus fromWire(String? value) {
    switch (value) {
      case 'taken':
        return RelayStatus.taken;
      case 'done':
        return RelayStatus.done;
      case 'missed':
        return RelayStatus.missed;
      case 'scheduled':
      default:
        return RelayStatus.scheduled;
    }
  }

  String get wireValue => name;
}

/// Satu baris pada papan giliran (timeline porsi Estafet).
///
/// Papan **selalu urut waktu** (hari → jam) dan tidak pernah dikelompokkan per
/// anggota (`docs/khatam-group-ui.md` §7).
class KhatamRelaySlot extends Equatable {
  final String id;

  final int dayNumber;
  final DateTime date;

  /// Slot jam, mis. "05:00 – 14:00".
  final String timeRange;

  /// Rentang ayat siap tampil, mis. "Al-Baqarah 21 – 141".
  final String verseRange;

  /// Posisi awal porsi terstruktur. `null` bila data terstruktur tak tersedia —
  /// kartu jatuh ke [verseRange].
  final Position? start;

  /// Posisi akhir porsi terstruktur. `null` mengikuti aturan [start].
  final Position? end;

  /// Jumlah ayat porsi, bila diketahui.
  final int? verseCount;

  final RelayStatus status;

  /// Identitas pemegang porsi (`docs/api-contract.md` §3.20.0 `RelaySlotMember`).
  ///
  /// **Satu-satunya tempat nama pemegang dibawa pada relay.** Papan giliran
  /// **tidak** menyembunyikan identitas pemegang — nama selalu tampil untuk
  /// host maupun anggota biasa. Jadi `null` selalu berarti "Belum dipegang"
  /// (bukan "tersembunyi").
  final RelaySlotMember? member;

  /// **`true` bila porsi ini milik pemanggil** (`docs/api-contract.md`
  /// §3.20.0).
  ///
  /// Ini satu-satunya sumber kebenaran untuk "giliranmu" — **jangan**
  /// menyimpulkannya dari [status]. Sejak §3.20.0 `status` `scheduled`
  /// **termasuk** porsi hari ini yang gilirannya sedang berjalan; `taken`
  /// justru berarti porsi sudah diambil/dibaca. Menyimpulkan "giliranmu" dari
  /// `status` membuat porsi `scheduled` hari ini hilang dari layar.
  final bool isMe;

  /// Porsi terbuka untuk diambil siapa pun → tampilkan tombol "Ambil".
  ///
  /// `true` = belum ada pemegang dan boleh diambil. Pemicunya **belum ada
  /// pemegang**, bukan porsi terlewat.
  final bool isOpenForRelay;

  /// Porsi sudah **lewat hari gilirannya** dan belum tuntas
  /// (`docs/api-contract.md` §3.20.0).
  ///
  /// Porsi seperti ini tetap milik pemegangnya, sekaligus terbuka untuk dibantu
  /// orang lain. UI menandainya "Lewat tenggat" — netral, tanpa nada gagal.
  final bool isOverdue;

  /// Ringkasan sesi baca **porsi ini** (`docs/api-contract.md` §3.20.3), atau
  /// `null` bila porsi belum punya sesi.
  ///
  /// Diisi untuk porsi siapa pun (bukan hanya milik pemanggil), tetapi
  /// [RelaySlotSessionSummary.resumePosition] di dalamnya tetap `null` untuk
  /// porsi orang lain. **Jangan** menyimpulkan "ada sesi ⇒ ada posisi lanjut".
  final RelaySlotSessionSummary? sessionSummary;

  /// **Ayat berikutnya yang belum dibaca** — ujung sesi terjauh + 1
  /// (`docs/api-contract.md` §3.20.0).
  ///
  /// Hanya terisi bila [isMe] `true` dan porsi masih `scheduled`/`taken`;
  /// `null` untuk porsi orang lain, porsi yang belum pernah dibaca, dan porsi
  /// `done`/`missed`. Dipakai reader grup untuk membuka & auto-scroll ke posisi
  /// lanjutan sesi pemanggil.
  ///
  /// ⚠️ **Jangan** pakai ini untuk menentukan "giliranmu" — pakai [isMe].
  /// `resumeFrom:null` tidak berarti porsi bukan milikmu; bisa saja kamu belum
  /// mulai membaca.
  final Position? resumeFrom;

  const KhatamRelaySlot({
    required this.id,
    required this.dayNumber,
    required this.date,
    required this.timeRange,
    required this.verseRange,
    this.start,
    this.end,
    this.verseCount,
    required this.status,
    this.member,
    this.isMe = false,
    this.isOpenForRelay = false,
    this.isOverdue = false,
    this.resumeFrom,
    this.sessionSummary,
  });

  /// Teks pemegang porsi sesuai aturan tampilan.
  String get holderLabel {
    final name = member?.name;
    if (name == null || name.isEmpty) return 'Belum dipegang';
    return name;
  }

  /// Label rentang bacaan mulai dari [resume] sampai akhir porsi — dipakai
  /// popup konfirmasi dan header reader saat melanjutkan sesi, supaya yang
  /// tampil adalah sisa bacaan, bukan target porsi secara utuh.
  String verseRangeFrom(Position resume) {
    final end = this.end;
    if (end == null) return verseRange;
    final isBeyondEnd =
        resume.surah > end.surah ||
        (resume.surah == end.surah && resume.verse > end.verse);
    if (isBeyondEnd) return verseRange;
    final resumeSurahName = resume.surahNameId.isNotEmpty
        ? resume.surahNameId
        : (resume.surah >= 1 && resume.surah <= quranSurahs.length
              ? quranSurahs[resume.surah - 1].name
              : verseRange);
    final endSurahName = end.surahNameId.isNotEmpty
        ? end.surahNameId
        : (end.surah >= 1 && end.surah <= quranSurahs.length
              ? quranSurahs[end.surah - 1].name
              : resumeSurahName);
    final resumeVerse = resume.verse > 0 ? resume.verse : 1;
    final endVerse = end.verse > 0 ? end.verse : 1;
    if (resume.surah == end.surah || resumeSurahName == endSurahName) {
      return '$resumeSurahName $resumeVerse → $endVerse';
    }
    return '$resumeSurahName $resumeVerse → $endSurahName $endVerse';
  }

  /// `true` bila porsi ini milik pemanggil — dasar "giliranmu".
  ///
  /// Sama dengan [isMe]; disediakan sebagai nama yang membaca maksud di sisi
  /// UI. **Jangan** simpulkan "giliranmu" dari [status]
  /// (`docs/api-contract.md` §3.20.0): porsi `scheduled` hari ini justru bisa
  /// jadi giliran pemanggil yang harus segera dibaca.
  bool get isMine => isMe;

  bool get isScheduled => status == RelayStatus.scheduled;
  bool get isTaken => status == RelayStatus.taken;
  bool get isDone => status == RelayStatus.done;
  bool get isMissed => status == RelayStatus.missed;

  /// `true` bila porsi ini punya titik lanjut sesi ([resumeFrom] terisi).
  bool get hasResume => resumeFrom != null;

  /// Porsi hari ini, menurut [now] (abaikan jam).
  bool isToday({DateTime? now}) {
    final today = now ?? DateTime.now();
    return isSameCalendarDay(date, today);
  }

  /// Porsi jatuh **besok**, menurut [now].
  bool isTomorrow({DateTime? now}) {
    final tomorrow = dateOnly(now ?? DateTime.now())
        .add(const Duration(days: 1));
    return isSameCalendarDay(date, tomorrow);
  }

  /// Porsi jatuh pada hari **sebelum** hari ini (tenggatnya sudah lewat),
  /// menurut [now]. Berlawanan dengan [isToday] & [isTomorrow].
  bool isPast({DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    return dateOnly(date).isBefore(today);
  }

  /// Bahasa baca singkat untuk tombol aksi porsi milik pemanggil.
  ///
  /// `scheduled` = giliran hari ini yang belum diambil → "Mulai baca";
  /// `taken` = sudah diambil → "Lanjut baca"; `done` → "Baca lagi hari ini";
  /// `missed` → "Baca sekarang". Semua status **boleh dibaca** — [status]
  /// bukan gerbang untuk menyembunyikan tombol baca.
  String get readActionLabel {
    switch (status) {
      case RelayStatus.taken:
        return 'Lanjut baca';
      case RelayStatus.done:
        return 'Baca lagi hari ini';
      case RelayStatus.missed:
        return 'Baca sekarang';
      case RelayStatus.scheduled:
        return 'Mulai baca';
    }
  }

  KhatamRelaySlot copyWith({
    RelayStatus? status,
    RelaySlotMember? member,
    bool? isMe,
    bool? isOpenForRelay,
    bool? isOverdue,
    Position? resumeFrom,
    RelaySlotSessionSummary? sessionSummary,
  }) {
    return KhatamRelaySlot(
      id: id,
      dayNumber: dayNumber,
      date: date,
      timeRange: timeRange,
      verseRange: verseRange,
      start: start,
      end: end,
      verseCount: verseCount,
      status: status ?? this.status,
      member: member ?? this.member,
      isMe: isMe ?? this.isMe,
      isOpenForRelay: isOpenForRelay ?? this.isOpenForRelay,
      isOverdue: isOverdue ?? this.isOverdue,
      resumeFrom: resumeFrom ?? this.resumeFrom,
      sessionSummary: sessionSummary ?? this.sessionSummary,
    );
  }

  @override
  List<Object?> get props => [
    id,
    dayNumber,
    date,
    timeRange,
    verseRange,
    start,
    end,
    verseCount,
    status,
    member,
    isMe,
    isOpenForRelay,
    isOverdue,
    resumeFrom,
    sessionSummary,
  ];
}
