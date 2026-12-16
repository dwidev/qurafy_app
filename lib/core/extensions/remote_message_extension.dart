import 'package:firebase_messaging/firebase_messaging.dart';

import '../../features/notification/domain/entities/notification_category.dart';
import '../../features/notification/domain/entities/notification_push_payload.dart';
import '../../features/reminders/domain/entities/reminder_kind.dart';

/// Extension pada [RemoteMessage] untuk membedakan jalur push Qurafy.
///
/// Jalur pengingat dan pemberitahuan sistem memakai struktur `data` berbeda:
/// - Pemberitahuan sistem (`docs/api-contract.md` §5.7) selalu membawa `category`.
/// - Pengingat (`docs/api-contract.md` §4.7) membawa `kind` dan `reminderLogId`,
///   tanpa `category`.
extension RemoteMessageX on RemoteMessage {
  /// Apakah pesan ini adalah pemberitahuan sistem (mutiara ayat atau pencapaian).
  bool get isSystemNotification =>
      data['category'] != null && data['category'].toString().trim().isNotEmpty;

  /// Apakah pesan ini push pengingat Haid Pause hari H.
  bool get isHaidPause =>
      data['type'] == 'haid_pause' ||
      data['deepLink'] == NotificationPushPayload.haidPauseDeepLink;

  /// Apakah pesan ini adalah peristiwa entitlement langganan.
  ///
  /// Data-only, tanpa `category` maupun `kind`: jalurnya sama sekali terpisah
  /// dari pengingat dan pemberitahuan sistem.
  bool get isEntitlement => data['type'] == 'entitlement';

  /// Alasan perubahan entitlement (`purchase`, `renewal`, `grace`, ...).
  String? get entitlementReason => data['reason'] as String?;

  /// ID peristiwa entitlement untuk dedupe dan penelusuran.
  String? get entitlementEventId => data['eventId'] as String?;

  /// Apakah pesan ini adalah pengingat rencana khatam.
  bool get isReminder => !isSystemNotification && !isEntitlement;

  /// Kategori pemberitahuan sistem (`hikmah`, `pencapaian`, `reminder`), bila ada.
  NotificationCategory? get systemCategory =>
      NotificationCategory.tryParse(data['category'] as String?);

  /// ID notifikasi sistem untuk pelaporan `PATCH /notifications/:id`.
  String? get systemNotificationId => data['notificationId'] as String?;

  /// Penunjuk ayat untuk mutiara ayat (misal: "3:133").
  String? get verseKey => data['verseKey'] as String?;

  /// Jenis pengingat rencana khatam jika pesan berasal dari jalur pengingat.
  ReminderKind? get reminderKind =>
      ReminderKind.tryParse(data['kind'] as String?);

  /// ID log pengingat untuk pelaporan `POST /reminders/:id/opened`.
  String? get reminderLogId => data['reminderLogId'] as String?;
}
