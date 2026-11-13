/// Referensi kartu bagikan hasil tilawah.
///
/// Setelah jadwal selesai dibaca, pembaca hanya membawa id — bukan angka
/// capaiannya. Halaman kartu memuat ringkasan final dari server, sehingga tidak
/// ada lagi kartu "0 menit" karena state BLoC belum sempat diperbarui.
sealed class ShareCardSessionReference {
  const ShareCardSessionReference();
}

/// Kartu satu jadwal Khatam personal (`docs/api-contract.md` §3.19).
final class ShareCardScheduleReference extends ShareCardSessionReference {
  final String scheduleId;

  const ShareCardScheduleReference(this.scheduleId);
}

/// Kartu satu porsi Khatam Bareng (`docs/api-contract.md` §3.20.23).
final class ShareCardRelayReference extends ShareCardSessionReference {
  final String groupId;
  final String slotId;

  const ShareCardRelayReference({required this.groupId, required this.slotId});
}

/// Membaca referensi dari query rute kartu bagikan.
///
/// Id dibawa di URL, bukan `extra`, supaya halaman tetap benar setelah restore
/// rute/deep link — dan rute tidak perlu menebak tipe payload.
ShareCardSessionReference? shareCardSessionReferenceFromQuery(
  Map<String, String> query,
) {
  final scheduleId = query['scheduleId'];
  if (scheduleId != null && scheduleId.isNotEmpty) {
    return ShareCardScheduleReference(scheduleId);
  }

  final groupId = query['groupId'];
  final slotId = query['slotId'];
  if (groupId != null &&
      groupId.isNotEmpty &&
      slotId != null &&
      slotId.isNotEmpty) {
    return ShareCardRelayReference(groupId: groupId, slotId: slotId);
  }

  return null;
}
