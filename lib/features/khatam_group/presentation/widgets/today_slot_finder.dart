import '../../domain/entities/khatam_relay_slot.dart';

/// Logika murni pemilihan porsi "hari ini" pada layar Detail grup.
///
/// Sengaja dipisah dari widget agar bisa diuji tanpa membangun pohon widget
/// (dan tanpa ikut menarik seluruh graf rute lewat `app_router.dart`).
///
/// Semua fungsi memakai "hari ini" dari [now] yang bisa disuntik — pengujian
/// jadi deterministik, tak bergantung jam mesin.

/// Apakah [date] jatuh pada hari yang sama dengan [now] (abaikan jam).
bool isSameDay(DateTime date, DateTime now) =>
    date.year == now.year && date.month == now.month && date.day == now.day;

/// Apakah porsi dipegang [name]. Pemegang tersembunyi tidak dihitung milik
/// siapa pun supaya tidak salah klaim.
bool isHeldBy(KhatamRelaySlot slot, String name) =>
    !slot.isHidden &&
    slot.holderName != null &&
    slot.holderName!.isNotEmpty &&
    slot.holderName == name;

/// Porsi terjadwal **hari ini** yang bukan milik [myName] — entah terbuka
/// (belum dipegang) atau dipegang anggota lain tapi belum berjalan.
///
/// Dipakai agar zona "giliran hari ini" tetap memberi kabar ketika satu-satunya
/// porsi hari ini bukan giliranku: porsi terbuka diprioritaskan (bisa langsung
/// diambil), lalu yang dipegang orang lain.
///
/// Mengembalikan `null` bila tak ada porsi terjadwal hari ini untuk orang lain
/// (mis. semua porsi hari ini milikku, atau tak ada porsi hari ini sama sekali).
KhatamRelaySlot? findTodayScheduled(
  List<KhatamRelaySlot> slots,
  String? myName, {
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  KhatamRelaySlot? heldByOther;
  KhatamRelaySlot? open;
  for (final slot in slots) {
    if (slot.status != RelayStatus.scheduled) continue;
    if (!isSameDay(slot.date, today)) continue;
    if (isHeldBy(slot, myName ?? '')) continue; // giliranku ditangani lain
    if (slot.isOpenForRelay) {
      open ??= slot;
    } else {
      // Terjadwal, hari ini, bukan milikku: dipegang orang lain atau (jarang)
      // belum dipegang tapi bukan porsi terbuka — keduanya layak dikabarkan.
      heldByOther ??= slot;
    }
  }
  return open ?? heldByOther;
}
