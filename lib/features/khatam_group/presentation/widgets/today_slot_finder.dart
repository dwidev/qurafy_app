import '../../domain/entities/khatam_relay_slot.dart';

/// Logika murni pemilihan porsi "hari ini" pada layar Detail grup.
///
/// Sengaja dipisah dari widget agar bisa diuji tanpa membangun pohon widget
/// (dan tanpa ikut menarik seluruh graf rute lewat `app_router.dart`).
///
/// Semua fungsi memakai "hari ini" dari [now] yang bisa disuntik — pengujian
/// jadi deterministik, tak bergantung jam mesin.
///
/// **"Giliranmu" ditentukan oleh [KhatamRelaySlot.isMe], bukan `status`**
/// (`docs/api-contract.md` §3.20.0). Sejak §3.20.0 `status` `scheduled`
/// **termasuk** porsi hari ini yang gilirannya sedang berjalan; `running`
/// justru berarti porsi sudah diambil/dibaca. Menyimpulkan "giliranmu" dari
/// `status` membuat porsi `scheduled` hari ini hilang dari layar.

/// Apakah [date] jatuh pada hari yang sama dengan [now] (abaikan jam).
bool isSameDay(DateTime date, DateTime now) =>
    date.year == now.year && date.month == now.month && date.day == now.day;

/// Porsi **milikku hari ini** — dasar zona "giliranmu".
///
/// Memilih dari [slots] porsi yang [KhatamRelaySlot.isMe] `true` dan jatuh pada
/// hari ini. Porsi yang sudah [RelayStatus.done] tidak dianggap giliran aktif.
///
/// Bila ada lebih dari satu (mis. porsi `running` yang sudah kuambil dan porsi
/// `scheduled` lain di hari sama), yang **`running`** diprioritaskan: porsi itu
/// sudah mulai dibaca, jadi paling relevan untuk "lanjut baca". Status lain
/// (`scheduled` — termasuk giliran hari ini yang belum diambil, juga `missed`)
/// tetap layak ditampilkan dengan tombol baca.
///
/// Mengembalikan `null` bila tak ada porsi milikku hari ini.
KhatamRelaySlot? findMyTodaySlot(List<KhatamRelaySlot> slots, {DateTime? now}) {
  final today = now ?? DateTime.now();
  KhatamRelaySlot? scheduled;
  for (final slot in slots) {
    if (!slot.isMe) continue;
    if (!isSameDay(slot.date, today)) continue;
    if (slot.status == RelayStatus.done) continue;
    // `running` = sudah kuambil → paling relevan, langsung menang.
    if (slot.status == RelayStatus.running) return slot;
    scheduled ??= slot;
  }
  return scheduled;
}

/// Porsi **hari ini yang bukan giliranku** — entah terbuka (belum dipegang,
/// bisa langsung diambil) atau dipegang anggota lain.
///
/// Dipakai agar zona "giliran hari ini" tetap memberi kabar ketika satu-satunya
/// porsi hari ini bukan giliranku. Porsi **terbuka** diprioritaskan (bisa
/// langsung diambil lewat tombol "Ambil"); bila tak ada yang terbuka, porsi
/// `scheduled` hari ini (belum berjalan, dipegang orang lain atau belum
/// dipegang) tetap layak dikabarkan.
///
/// Seleksi memakai [KhatamRelaySlot.isMe]; porsi milikku diabaikan karena
/// ditangani [findMyTodaySlot].
///
/// Mengembalikan `null` bila tak ada porsi hari ini untuk orang lain.
KhatamRelaySlot? findTodayScheduled(
  List<KhatamRelaySlot> slots, {
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  KhatamRelaySlot? heldByOther;
  KhatamRelaySlot? open;
  for (final slot in slots) {
    if (slot.isMe) continue; // giliranku ditangani findMyTodaySlot
    if (!isSameDay(slot.date, today)) continue;
    if (slot.isOpenForRelay) {
      open ??= slot;
    } else if (slot.status == RelayStatus.scheduled) {
      // Terjadwal, hari ini, bukan milikku: dipegang orang lain atau (jarang)
      // belum dipegang tapi bukan porsi terbuka — keduanya layak dikabarkan.
      heldByOther ??= slot;
    }
  }
  return open ?? heldByOther;
}
