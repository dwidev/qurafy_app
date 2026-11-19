import '../../../milestone/domain/entities/milestone_overlay.dart';
import '../../../share_card/domain/entities/share_card_session_reference.dart';

/// Hasil yang dibawa pulang pembaca setelah jadwal hari ini tuntas.
///
/// Isinya hanya emoji perasaan dan **referensi** jadwal/porsi yang dibaca —
/// bukan angka capaian. Halaman kartu bagikan memuat ringkasannya sendiri dari
/// server (§3.19 / §3.20.23), jadi tidak ada angka yang bisa basi di perjalanan.
///
/// Lencana baru ikut dibawa, bukan ditampilkan di halaman reader: halaman plan
/// menampilkan overlay "Alhamdulillah" (hujan emoji) lebih dulu, dan trophy baru
/// muncul setelah overlay itu ditutup.
class KhatamScheduleCompletion {
  final String? emoji;
  final ShareCardSessionReference? reference;
  final MilestoneOverlay? milestone;

  const KhatamScheduleCompletion({this.emoji, this.reference, this.milestone});
}
