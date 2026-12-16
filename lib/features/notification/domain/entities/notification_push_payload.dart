import 'package:equatable/equatable.dart';

import 'notification_category.dart';
import 'notification_target.dart';

/// Isi `data` pesan FCM pemberitahuan sistem (`docs/api-contract.md` §5.7).
///
/// Jalur ini terpisah dari pengingat: pemberitahuan sistem memakai
/// [notificationId] yang dilaporkan lewat `PATCH /notifications/:id`, sedangkan
/// pengingat memakai `reminderLogId` yang dilaporkan lewat
/// `POST /reminders/:id/opened`. Keduanya tidak boleh tertukar — server menjawab
/// sukses untuk keduanya, sehingga kekeliruannya tidak terlihat sebagai gagal.
///
/// Teks notifikasi tidak ada di sini: `title` dan `body` disusun server dan
/// ditampilkan apa adanya.
class NotificationPushPayload extends Equatable {
  final NotificationCategory? category;

  /// Kosakata jenis milik server, tidak dipakai untuk perilaku aplikasi.
  final String? kind;

  /// Dikirim balik ke `PATCH /notifications/:id` saat pemberitahuan dibuka.
  final String? notificationId;

  /// Ayat yang ditunjuk pemberitahuan mutiara ayat, mis. `"3:133"`.
  final String? verseKey;

  /// Awal pekan rekap mingguan, `"YYYY-MM-DD"` — sepadan dengan `weekStart`
  /// pada payload baris daftar (§5.1) dan pada `data` push (§5.7). Dipakai
  /// untuk membuka halaman rekap pekan yang benar.
  final String? weekStart;

  /// Tipe push khusus, mis. `haid_pause` untuk pengingat hari H.
  final String? type;

  /// Tautan dalam aplikasi dari server, mis. `qurafy://haid/pause`.
  final String? deepLink;

  /// Periode haid yang dirujuk push pengingat hari H. Kehadirannya menandakan
  /// tujuan Haid Pause, terlepas dari kategori server.
  final String? periodId;

  const NotificationPushPayload({
    this.category,
    this.kind,
    this.notificationId,
    this.verseKey,
    this.weekStart,
    this.type,
    this.deepLink,
    this.periodId,
  });

  factory NotificationPushPayload.fromData(Map<String, dynamic> data) {
    return NotificationPushPayload(
      category: NotificationCategory.tryParse(data['category'] as String?),
      kind: data['kind'] as String?,
      notificationId: data['notificationId'] as String?,
      verseKey: data['verseKey'] as String?,
      weekStart: data['weekStart'] as String?,
      type: data['type'] as String?,
      deepLink: data['deepLink'] as String?,
      periodId: data['periodId'] as String?,
    );
  }

  bool get hasNotificationId =>
      notificationId != null && notificationId!.isNotEmpty;

  static const String haidPauseDeepLink = 'qurafy://haid/pause';

  bool get isHaidPause =>
      type == 'haid_pause' ||
      kind == 'haid_pause' ||
      deepLink == haidPauseDeepLink ||
      (periodId != null && periodId!.isNotEmpty);

  /// Tujuan yang dibuka saat pemberitahuan diketuk, diturunkan dengan aturan
  /// yang sama seperti baris pada daftar.
  NotificationTarget? get target {
    if (isHaidPause) return HaidPauseTarget(periodId: periodId);

    final parsed = category;
    if (parsed == null) return null;

    return NotificationTarget.fromPayload(parsed, {
      if (verseKey != null) 'verseKey': verseKey,
      if (weekStart != null) 'weekStart': weekStart,
    });
  }

  @override
  List<Object?> get props => [
    category,
    kind,
    notificationId,
    verseKey,
    weekStart,
    type,
    deepLink,
    periodId,
  ];
}
