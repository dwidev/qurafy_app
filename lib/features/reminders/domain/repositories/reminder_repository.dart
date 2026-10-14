import '../entities/reminder_kind.dart';
import '../entities/reminder_settings.dart';
import '../entities/reminder_update.dart';

abstract class ReminderRepository {
  /// Perubahan preferensi dari server, dipancarkan setelah setiap tulis.
  Stream<ReminderSettings> get onRemindersUpdated;

  /// Read model terakhir yang pernah dibaca dari server, bila ada. Dipakai
  /// supaya layar pengaturan bisa tampil segera dengan nilai terakhir, lalu
  /// disegarkan — bukan menampilkan kerangka kosong.
  ReminderSettings? get cachedReminders;

  Future<ReminderSettings> getReminders();

  /// Mengembalikan read model penuh dari response `PATCH`, jadi pemanggil
  /// tidak perlu `GET` ulang untuk melihat `effectiveSendTime` hasil
  /// pergeseran jam tenang (`docs/api-contract.md` §4.2).
  Future<ReminderSettings> updateReminders(ReminderUpdate update);

  /// Memadamkan pengingat dalam satu langkah. [kind] null berarti seluruh
  /// jenis. Endpoint-nya idempoten, jadi memanggilnya berkali-kali aman.
  Future<void> disableReminders({ReminderKind? kind});

  Future<void> registerDevice({
    required String token,
    required String platform,
    String? deviceId,
  });

  Future<void> unregisterDevice({required String token});

  /// Mencatat bahwa pengingat dibuka. Server selalu menjawab `204`, termasuk
  /// untuk id yang tidak dikenal, jadi pemanggil tidak perlu menangani
  /// kegagalan "terlambat mencatat".
  Future<void> recordOpened(String reminderLogId, {String? source});

  /// Membuang salinan di memori, dipakai saat pengguna keluar dari akun.
  void clearCache();
}
