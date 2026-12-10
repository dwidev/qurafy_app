import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../extensions/remote_message_extension.dart';
import 'entitlement_dirty_flag.dart';
import '../storage/qurafy_preference_store.dart';

/// Handler FCM saat aplikasi di latar atau mati.
///
/// Hanya menulis penanda; penyegaran entitlement terjadi saat aplikasi
/// kembali ke depan. Tidak ada jaringan, cubit, atau teks di sini.
@pragma('vm:entry-point')
Future<void> entitlementBackgroundHandler(RemoteMessage message) async {
  try {
    if (!message.isEntitlement) return;

    final prefs = await SharedPreferences.getInstance();
    await EntitlementDirtyFlag.mark(
      QurafyPreferenceStore(prefs),
      reason: message.entitlementReason,
      eventId: message.entitlementEventId,
      at: DateTime.now().millisecondsSinceEpoch,
    );
  } catch (_) {
    // Handler latar tidak boleh melempar: kegagalan penanda cukup diabaikan.
  }
}
