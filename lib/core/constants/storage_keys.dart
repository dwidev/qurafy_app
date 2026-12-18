class StorageKeys {
  const StorageKeys._();

  static const String accessToken = 'auth_access_token';
  static const String refreshToken = 'auth_refresh_token';
  static const String tokenExpiresAt = 'auth_token_expires_at';
  static const String userProfile = 'auth_user_profile';
  static const String appTheme = 'settings_theme';
  static const String readerSettings = 'settings_reader';

  /// Preferensi pemutar murottal sebagai satu JSON. Sufiks versi menjaga data
  /// lama tetap terbaca saat bentuk penyimpanan berubah.
  static const String mediaSettings = 'media_settings_v1';

  /// Riwayat surah yang pernah diputar sebagai satu JSON list, per perangkat.
  /// Maksimal 20 entri terbaru; lihat `playbackHistoryLimit`.
  static const String playbackHistory = 'media_playback_history_v1';

  /// Draft sesi baca untuk recovery — dipakai mushaf fisik & reader digital
  /// (`ReadingSessionDraft`). Nilai `read_focus_session` dipertahankan dari
  /// versi lama (`FocusSession`) agar draft yang sedang berjalan tidak hilang.
  static const String focusSession = 'read_focus_session';

  /// Hitungan zikir bebas perangkat; dibersihkan saat logout agar akun baru
  /// mulai dari nol.
  static const String zikirSession = 'zikir_session';
  static const String focusLockConfig = 'read_focus_lock_config';
  static const String weeklyRecapDismissed = 'weekly_recap_dismissed';
  static const String locationOnboardingDone = 'onboarding_location_done';

  /// Preferensi suara waktu sholat (mode, sakelar induk, waktu aktif).
  /// Per perangkat, bukan per akun: alarm dan berkas bunyi hidup di perangkat.
  static const String adhanSettings = 'adhan_settings_v1';

  /// Pemetaan `habitId` → ID notifikasi lokal untuk alarm habit.
  /// Disimpan per perangkat agar jadwal ulang memakai ID yang sama.
  static const String habitReminderIds = 'habit_reminder_ids_v1';

  /// Harga emas terakhir (rupiah per troy ounce) dan waktu simpannya, dipakai
  /// kalkulator zakat saat jaringan gagal.
  static const String goldPriceIdrPerOunce = 'zakat_gold_price_idr_per_ounce';
  static const String goldPriceSavedAt = 'zakat_gold_price_saved_at';

  /// Sekali tampil, panduan gestur mushaf tidak ditampilkan lagi di perangkat
  /// ini — baik dari reader mushaf biasa maupun sesi khatam.
  static const String mushafGestureTutorialSeen =
      'mushaf_gesture_tutorial_seen';

  /// Cache snapshot entitlement (`GET /api/v1/me/entitlements`) per pengguna.
  ///
  /// Kunci disimpan dengan sufiks `userId` karena satu perangkat bisa dipakai
  /// lebih dari satu akun: cache akun A tidak boleh terbaca saat akun B masuk.
  /// Bentuk: `entitlements_cache_<userId>`.
  static const String entitlementsCachePrefix = 'entitlements_cache_';

  static String entitlementsCache(String userId) =>
      '$entitlementsCachePrefix$userId';
}
