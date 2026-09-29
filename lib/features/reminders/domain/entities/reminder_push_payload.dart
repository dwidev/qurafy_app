import 'package:equatable/equatable.dart';

import 'reminder_kind.dart';

/// Isi `data` pesan FCM (`docs/api-contract.md` §4.7).
///
/// Teks notifikasi tidak ada di sini: `title` dan `body` disusun server dan
/// ditampilkan apa adanya, tidak pernah disusun ulang di aplikasi.
class ReminderPushPayload extends Equatable {
  final ReminderKind? kind;

  /// Dikirim balik ke `POST /reminders/:id/opened` saat notifikasi diketuk.
  final String? reminderLogId;
  final String? planId;

  const ReminderPushPayload({this.kind, this.reminderLogId, this.planId});

  factory ReminderPushPayload.fromData(Map<String, dynamic> data) {
    return ReminderPushPayload(
      kind: ReminderKind.tryParse(data['kind'] as String?),
      reminderLogId: data['reminderLogId'] as String?,
      planId: data['planId'] as String?,
    );
  }

  bool get hasLogId => reminderLogId != null && reminderLogId!.isNotEmpty;

  @override
  List<Object?> get props => [kind, reminderLogId, planId];
}
