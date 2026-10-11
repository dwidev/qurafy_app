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
        // Ringkasan mingguan dibuka dari banner di home, yang tahu minggu mana
        // yang harus ditampilkan. Pemberitahuan ini tidak membawa `weekStart`,
        // dan menebaknya akan membuka rekap minggu yang salah — lebih baik
        // kartunya diam.
        return null;
      case NotificationCategory.kelompok:
        // Kabar kelompok menunjuk ke grup tertentu, dan `read-all` maupun
        // payload-nya tidak memuat `groupId` di sini. Membuka layar kelompok
        // tanpa tahu grup mana yang dimaksud hanya menyesatkan.
        return null;
    }
  }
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
