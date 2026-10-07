import 'package:equatable/equatable.dart';

import 'calendar_day.dart';
import 'khatam_group_member.dart';
import 'khatam_relay_slot.dart';

/// Satu hari pada papan giliran: tanggal + porsi-porsinya (urut waktu).
class KhatamRelayDay extends Equatable {
  final DateTime date;
  final List<KhatamRelaySlot> slots;

  const KhatamRelayDay({required this.date, required this.slots});

  @override
  List<Object?> get props => [date, slots];
}

/// Papan giliran: kumpulan porsi yang sudah disatukan, dengan seluruh aturan
/// pemilihan & agregat sebagai method domain murni.
///
/// View/bloc **tidak** lagi menghitung sendiri "giliran hari ini", "porsi
/// terbuka", "giliran berikutnya", atau ringkasan papan — semua tinggal
/// memanggil method di sini. `now` selalu bisa disuntik agar uji deterministik.
///
/// Prinsip yang dipegang (`docs/api-contract.md` §3.20.0):
/// - **"Giliranmu" ditentukan [KhatamRelaySlot.isMe], bukan `status`.** Porsi
///   `scheduled` hari ini justru giliran yang harus segera dibaca.
/// - `running` berarti porsi sudah diambil/dibaca, bukan "sedang giliran".
/// - `timeRange` hanya perkiraan; yang mengikat adalah `date`.
class KhatamRelayBoard extends Equatable {
  /// Porsi yang sudah disatukan ([relaySlots] ∪ [openRelaySlots]) sesuai
  /// kebutuhan layar pemanggil.
  final List<KhatamRelaySlot> slots;

  const KhatamRelayBoard(this.slots);

  const KhatamRelayBoard.empty() : slots = const [];

  bool get isEmpty => slots.isEmpty;
  bool get isNotEmpty => slots.isNotEmpty;

  /// Total porsi pada papan.
  int get total => slots.length;

  /// Jumlah porsi terbuka untuk diambil siapa pun.
  int get openCount => slots.where((s) => s.isOpenForRelay).length;

  /// Jumlah porsi selesai.
  int get doneCount => slots.where((s) => s.isDone).length;

  /// Porsi terbuka, urut kemunculan.
  List<KhatamRelaySlot> get openSlots =>
      slots.where((s) => s.isOpenForRelay).toList();

  /// Porsi **belum selesai yang akan dibaca** pada/ setelah hari ini — dasar
  /// deret "Giliran berikutnya".
  ///
  /// Mencakup porsi `scheduled` **dan** `running` (sedang/sudah diambil tapi
  /// belum tuntas) dari **hari ini ke depan**, milik siapa pun — termasuk
  /// giliran anggota lain, karena deret ini menunjukkan apa yang akan dibaca
  /// berikutnya, bukan hanya giliran pemanggil. Urut apa adanya (papan sudah
  /// urut hari → jam).
  ///
  /// Porsi `done` (selesai) dan `missed` (lewat tenggat) tidak termasuk — bukan
  /// yang "akan dibaca". Porsi terbuka tetap disaring di [listedUpcoming] agar
  /// tak dobel dengan bilah "Bagian terbuka".
  List<KhatamRelaySlot> upcomingReads({DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    return slots
        .where(
          (s) =>
              (s.isScheduled || s.isRunning) &&
              !dateOnly(s.date).isBefore(today),
        )
        .toList();
  }

  /// Deret "Giliran berikutnya" yang ditampilkan — porsi terbuka disembunyikan
  /// (sudah tampil di bilah "Bagian terbuka", agar tak dobel).
  List<KhatamRelaySlot> listedUpcoming({DateTime? now}) =>
      upcomingReads(now: now).where((s) => !s.isOpenForRelay).toList();

  /// Porsi **milik pemanggil hari ini** — dasar zona "giliranmu".
  ///
  /// Porsi `running` (sudah kuambil) diprioritaskan karena paling relevan untuk
  /// "lanjut baca"; porsi `done` tidak dianggap giliran aktif. Mengembalikan
  /// `null` bila tak ada.
  KhatamRelaySlot? myTodaySlot({DateTime? now}) {
    final today = now ?? DateTime.now();
    KhatamRelaySlot? scheduled;
    for (final slot in slots) {
      if (!slot.isMine || !slot.isToday(now: today) || slot.isDone) continue;
      if (slot.isRunning) return slot;
      scheduled ??= slot;
    }
    return scheduled;
  }

  /// Porsi **hari ini yang bukan giliranku** — terbuka (bisa langsung diambil)
  /// atau dipegang anggota lain. Porsi terbuka diprioritaskan. Mengembalikan
  /// `null` bila tak ada.
  KhatamRelaySlot? todaySlotForOthers({DateTime? now}) {
    final today = now ?? DateTime.now();
    KhatamRelaySlot? heldByOther;
    KhatamRelaySlot? open;
    for (final slot in slots) {
      if (slot.isMine || !slot.isToday(now: today)) continue;
      if (slot.isOpenForRelay) {
        open ??= slot;
      } else if (slot.isScheduled) {
        heldByOther ??= slot;
      }
    }
    return open ?? heldByOther;
  }

  /// Mengelompokkan porsi per hari, urut waktu. Urutan hari mengikuti urutan
  /// kemunculan papan (sudah urut), bukan nama tanggal.
  List<KhatamRelayDay> groupedByDay() {
    final groups = <KhatamRelayDay>[];
    for (final slot in slots) {
      final key = dateOnly(slot.date);
      if (groups.isNotEmpty && isSameCalendarDay(groups.last.date, key)) {
        groups.last.slots.add(slot);
      } else {
        groups.add(KhatamRelayDay(date: key, slots: [slot]));
      }
    }
    return groups;
  }

  /// Anggota yang memegang [slot] — `null` bila tersembunyi, tak dipegang, atau
  /// namanya tak cocok dengan anggota mana pun.
  static KhatamGroupMember? holderOf(
    KhatamRelaySlot slot,
    List<KhatamGroupMember> members,
  ) {
    if (slot.isHidden) return null;
    final name = slot.holderName;
    if (name == null || name.isEmpty) return null;
    for (final member in members) {
      if (member.name == name) return member;
    }
    return null;
  }

  @override
  List<Object?> get props => [slots];
}
