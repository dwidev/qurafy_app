import 'package:equatable/equatable.dart';

import 'notification_category.dart';

/// Tujuan sebuah pemberitahuan, diterjemahkan dari `payload` yang dikirim
/// server (`docs/notifications.md` §4.3).
///
/// Nilainya sengaja bukan string rute: rute adalah urusan aplikasi, sedangkan
/// `payload` adalah kontrak server. Memisahkannya membuat daftar dan ketukan
/// notifikasi memakai logika tujuan yang sama, dan membuat lapisan domain
/// tetap bebas dari Flutter maupun `go_router`.
sealed class NotificationTarget extends Equatable {
  const NotificationTarget();

  /// Tujuan dari kategori dan `payload` sebuah pemberitahuan.
  ///
  /// Dipakai dua jalur yang berbeda — baris pada daftar dan `data` pada push
  /// (§5.7) — sehingga keduanya tidak dapat menyimpang. Null berarti
  /// pemberitahuan ini tidak membuka apa pun: lebih baik kartunya diam daripada
  /// membuka layar yang tidak berhubungan.
  static NotificationTarget? fromPayload(
    NotificationCategory category,
    Map<String, dynamic> payload,
  ) {
    switch (category) {
      case NotificationCategory.reminder:
      case NotificationCategory.pencapaian:
        // Rencana yang sudah selesai tetap dibuka di layar rencana; arsip
        // terpisah tidak ada, dan mengarang tujuan lain akan menyesatkan.
        //
        // `planId` tidak dipakai untuk menentukan rute: halaman rencana selalu
        // menampilkan rencana pengguna, dan push pencapaian memang tidak
        // membawa `planId` sama sekali (§5.7).
        return const KhatamPlanTarget();
      case NotificationCategory.hikmah:
        return QuranVerseTarget.tryParse(payload['verseKey'] as String?);
      case NotificationCategory.recap:
        // Ringkasan mingguan membawa `weekStart` di payload (`docs/api-contract.md`
        // §5.1), dan endpoint rekap memang butuh parameter itu (§8.3). Tanpa
        // `weekStart` yang terbaca, tujuan dikosongkan: menebak pekan akan
        // membuka rekap minggu yang salah, dan itu lebih buruk daripada kartu
        // yang diam.
        return WeeklyRecapTarget.tryParse(payload['weekStart'] as String?);
      case NotificationCategory.kelompok:
        // Kabar kelompok menunjuk ke grup tertentu, dan `read-all` maupun
        // payload-nya tidak memuat `groupId` di sini. Membuka layar kelompok
        // tanpa tahu grup mana yang dimaksud hanya menyesatkan.
        return null;
    }
  }
}

/// Halaman Haid Pause untuk push pengingat hari H.
class HaidPauseTarget extends NotificationTarget {
  final String? periodId;

  const HaidPauseTarget({this.periodId});

  @override
  List<Object?> get props => [periodId];
}

/// Layar rencana khatam. Dipakai pemberitahuan pengingat dan pemberitahuan
/// pencapaian — keduanya menunjuk ke pekerjaan membaca yang sama.
class KhatamPlanTarget extends NotificationTarget {
  const KhatamPlanTarget();

  @override
  List<Object?> get props => [];
}

/// Pembaca Al-Qur'an pada satu ayat, dari `payload.verseKey` berbentuk
/// `"3:133"`.
class QuranVerseTarget extends NotificationTarget {
  final int chapter;
  final int verse;

  const QuranVerseTarget({required this.chapter, required this.verse});

  /// Membaca `verseKey` dari server. Mengembalikan null bila bentuknya tidak
  /// terbaca — lebih baik tanpa tautan daripada membuka surah yang salah.
  static QuranVerseTarget? tryParse(String? verseKey) {
    if (verseKey == null) return null;

    final parts = verseKey.split(':');
    if (parts.length != 2) return null;

    final chapter = int.tryParse(parts[0]);
    final verse = int.tryParse(parts[1]);
    if (chapter == null || verse == null || chapter < 1 || verse < 1) {
      return null;
    }

    return QuranVerseTarget(chapter: chapter, verse: verse);
  }

  @override
  List<Object?> get props => [chapter, verse];
}

/// Rekap mingguan pada satu pekan, dari `payload.weekStart` berbentuk
/// `"YYYY-MM-DD"`.
class WeeklyRecapTarget extends NotificationTarget {
  /// Hari Senin awal pekan, apa adanya dalam bentuk `YYYY-MM-DD` — bentuk yang
  /// sama dipakai endpoint rekap (`weekStart`) dan rute halaman detail, jadi
  /// nilainya diteruskan tanpa diubah.
  final String weekStart;

  const WeeklyRecapTarget({required this.weekStart});

  /// Membaca `weekStart` dari server. Mengembalikan null bila tidak ada atau
  /// tidak terbaca sebagai `YYYY-MM-DD` — lebih baik tanpa tautan daripada
  /// membuka rekap pekan yang salah.
  static WeeklyRecapTarget? tryParse(String? weekStart) {
    if (weekStart == null) return null;
    if (!_dateOnly.hasMatch(weekStart)) return null;
    return WeeklyRecapTarget(weekStart: weekStart);
  }

  // Tanggal polos tanpa zona waktu. `DateTime.tryParse` menerima terlalu banyak
  // bentuk (termasuk waktu dan offset), sedangkan kontrak hanya pernah
  // mengirim `YYYY-MM-DD`; menerima lebih banyak dari itu berarti mengizinkan
  // nilai yang tidak berarti masuk ke query endpoint.
  static final RegExp _dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  @override
  List<Object?> get props => [weekStart];
}
