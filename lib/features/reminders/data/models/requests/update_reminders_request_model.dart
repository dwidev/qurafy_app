import '../../../domain/entities/reminder_update.dart';

/// Body `PATCH /api/v1/reminders` (`docs/api-contract.md` §4.2).
///
/// Field yang tidak berubah tidak dikirim sama sekali: `null` berarti "jangan
/// diubah", jadi koleksi-if di [toJson] bukan kerapian, melainkan bagian dari
/// arti request.
class UpdateRemindersRequestModel {
  final ReminderUpdate update;

  const UpdateRemindersRequestModel(this.update);

  factory UpdateRemindersRequestModel.fromDomain(ReminderUpdate update) {
    return UpdateRemindersRequestModel(update);
  }

  Map<String, dynamic> toJson() {
    final quietHours = _quietHoursJson();
    final kinds = _kindsJson();

    return {
      'sendHour': ?update.sendHour,
      'timezone': ?update.timezone,
      'quietHours': ?quietHours,
      'remindDuringPause': ?update.remindDuringPause,
      'kinds': ?kinds,
    };
  }

  /// Jam tenang hanya dikirim bila salah satu bagiannya berubah. Saat
  /// `enabled` false, server mengabaikan kedua menit itu, jadi keduanya tidak
  /// ikut dikirim bila tidak diminta.
  Map<String, dynamic>? _quietHoursJson() {
    final enabled = update.quietHoursEnabled;
    final start = update.quietHoursStartMinutes;
    final end = update.quietHoursEndMinutes;

    if (enabled == null && start == null && end == null) return null;

    return {'enabled': ?enabled, 'startMinutes': ?start, 'endMinutes': ?end};
  }

  Map<String, dynamic>? _kindsJson() {
    final kinds = update.kinds;
    if (kinds == null || kinds.isEmpty) return null;

    return {
      for (final entry in kinds.entries) entry.key.wireValue: entry.value,
    };
  }
}
