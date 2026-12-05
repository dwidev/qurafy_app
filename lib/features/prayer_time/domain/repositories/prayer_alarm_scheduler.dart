import '../entities/adhan_settings.dart';
import '../entities/prayer_alarm.dart';

/// Gerbang ke penjadwalan notifikasi milik sistem operasi.
///
/// Implementasinya ada di lapisan data karena menyentuh platform, tetapi
/// domain hanya perlu tahu kontrak ini sehingga use case tetap bisa diuji
/// dengan fake tanpa perangkat.
abstract class PrayerAlarmScheduler {
  /// Menyiapkan kanal (memakai [language]) dan memastikan plugin notifikasi
  /// siap dipakai.
  Future<void> initialize({required String language});

  /// Mendaftar ulang kanal yang sudah ada dengan nama untuk [language].
  ///
  /// Id kanal tidak berubah, jadi pengaturan kanal pengguna tetap berlaku.
  Future<void> refreshChannels({required String language});

  /// Membatalkan alarm lama lalu menjadwalkan [alarms] sesuai [settings].
  Future<void> schedule({
    required List<PrayerAlarm> alarms,
    required AdhanSettings settings,
    required String locationName,
    required String language,
    bool audibleInForeground = false,
  });

  /// Apakah OS mengizinkan alarm tepat waktu (Android 12+). Platform lain
  /// selalu `true`.
  Future<bool> canExactAlarm();

  /// Membuka layar izin alarm tepat waktu milik sistem.
  Future<bool> requestExactAlarmPermission();

  /// Membatalkan seluruh alarm milik fitur ini.
  Future<void> cancelAll();

  /// Payload notifikasi yang membuka aplikasi dari keadaan mati, sekali baca.
  Future<String?> consumeLaunchPayload();
}
