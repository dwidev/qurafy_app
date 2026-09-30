import '../entities/notification_category.dart';
import '../entities/notification_page_result.dart';
import '../entities/notification_preferences.dart';
import '../entities/notification_unread_count.dart';
import '../entities/notification_update.dart';

abstract class NotificationRepository {
  /// Perubahan jumlah belum dibaca, dipancarkan setelah setiap pembacaan atau
  /// penulisan. Dipakai lencana lonceng, yang hidup di layar lain dan harus
  /// ikut berubah saat pengguna menandai baca di daftar.
  Stream<NotificationUnreadCount> get onUnreadCountChanged;

  /// Nilai terakhir yang pernah dibaca dari server, bila ada. Lencana memakai
  /// ini supaya angka terakhir tetap tampil sementara penyegaran berjalan.
  NotificationUnreadCount? get cachedUnreadCount;

  Future<NotificationPageResult> getNotifications({
    NotificationCategory? category,
    int page = 1,
    int limit = 10,
    bool unreadOnly = false,
  });

  /// Menandai satu pemberitahuan sudah atau belum dibaca. Server selalu
  /// menjawab `204`, termasuk untuk id yang tidak dikenal, jadi pemanggil tidak
  /// perlu menangani kasus "tidak ditemukan".
  ///
  /// [category] dipakai untuk menyesuaikan lencana tanpa meminta ulang ke
  /// server. Bila tidak diketahui, lencana dibiarkan apa adanya dan
  /// direkonsiliasi oleh penyegaran berikutnya — lebih baik tertinggal satu
  /// penyegaran daripada menebak kategori dan menampilkan angka per tab yang
  /// salah.
  Future<void> markRead(
    String id, {
    bool isRead = true,
    NotificationCategory? category,
  });

  /// Menandai seluruh pemberitahuan terbaca, atau hanya satu kategori.
  /// Mengembalikan sisa jumlah belum dibaca dari respons, sehingga lencana
  /// dapat disetel tanpa permintaan lanjutan.
  Future<NotificationUnreadCount> markAllRead({NotificationCategory? category});

  Future<NotificationUnreadCount> getUnreadCount();

  Future<NotificationPreferences> getPreferences();

  /// Mengembalikan read model penuh dari response `PATCH`, jadi pemanggil tidak
  /// perlu `GET` ulang untuk melihat jam kirim hasil pergeseran jam tenang.
  Future<NotificationPreferences> updatePreferences(NotificationUpdate update);

  /// Membuang salinan di memori, dipakai saat pengguna keluar dari akun.
  void clearCache();
}
