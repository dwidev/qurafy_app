import '../../domain/entities/quiet_hours.dart';
import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_kind_state.dart';
import '../../domain/entities/reminder_settings.dart';
import 'quiet_hours_model.dart';
import 'reminder_kind_state_model.dart';

class ReminderSettingsModel extends ReminderSettings {
  const ReminderSettingsModel({
    super.offerAvailable,
    super.tier,
    super.maxPerDay,
    super.timezone,
    super.sendHour,
    super.effectiveSendTime,
    super.shifted,
    super.quietHours,
    super.remindDuringPause,
    super.kinds,
  });

  factory ReminderSettingsModel.fromJson(Map<String, dynamic> json) {
    final rawQuietHours = json['quietHours'];
    final rawKinds = json['kinds'];

    final kinds = <ReminderKindState>[];
    if (rawKinds is List) {
      for (final entry in rawKinds) {
        if (entry is! Map<String, dynamic>) continue;
        final parsed = ReminderKindStateModel.tryFromJson(entry);
        if (parsed != null) kinds.add(parsed);
      }
    }

    return ReminderSettingsModel(
      offerAvailable: json['offerAvailable'] as bool? ?? false,
      tier: ReminderTier.tryParse(json['tier'] as String?),
      maxPerDay: _toInt(json['maxPerDay']) ?? 1,
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
      sendHour: _toInt(json['sendHour']) ?? 20,
      effectiveSendTime: json['effectiveSendTime'] as String? ?? '',
      shifted: json['shifted'] as bool? ?? false,
      quietHours: rawQuietHours is Map<String, dynamic>
          ? QuietHoursModel.fromJson(rawQuietHours)
          : QuietHours.disabled,
      remindDuringPause: json['remindDuringPause'] as bool? ?? false,
      kinds: kinds,
    );
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
