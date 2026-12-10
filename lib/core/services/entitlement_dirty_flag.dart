import '../storage/qurafy_preference_store.dart';

/// Penanda bahwa perubahan entitlement tiba saat aplikasi tidak di depan.
///
/// Handler FCM latar tidak boleh menyentuh jaringan, cubit, atau terjemahan,
/// jadi ia hanya menulis fakta ini; konsumen berikutnya yang menyegarkan
/// status saat aplikasi kembali ke depan.
class EntitlementDirtyFlag {
  static const String dirtyKey = 'entitlement_dirty';
  static const String reasonKey = 'entitlement_reason';
  static const String eventIdKey = 'entitlement_event_id';
  static const String atKey = 'entitlement_at';

  static bool isSet(QurafyPreferenceStore store) =>
      store.read<bool>(dirtyKey) ?? false;

  static Future<void> mark(
    QurafyPreferenceStore store, {
    required String? reason,
    required String? eventId,
    required int at,
  }) async {
    await store.write(dirtyKey, true);
    await store.write(atKey, at);
    if (reason != null) await store.write(reasonKey, reason);
    if (eventId != null) await store.write(eventIdKey, eventId);
  }

  static Future<void> clear(QurafyPreferenceStore store) async {
    for (final key in [dirtyKey, reasonKey, eventIdKey, atKey]) {
      await store.remove(key);
    }
  }

  /// Menyegarkan sekali bila penanda terpasang, lalu membersihkannya.
  ///
  /// Mengembalikan `true` bila ada peristiwa yang dikonsumsi.
  static Future<bool> consume(
    QurafyPreferenceStore store,
    Future<void> Function() refresh,
  ) async {
    if (!isSet(store)) return false;
    try {
      await refresh();
    } finally {
      await clear(store);
    }
    return true;
  }
}
