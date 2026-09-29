import 'package:equatable/equatable.dart';

import 'quiet_hours.dart';
import 'reminder_kind.dart';
import 'reminder_kind_state.dart';

/// Preferensi pengingat pengguna, bentuknya persis payload `GET /reminders`
/// (`docs/api-contract.md` §4.1).
///
/// Dua field yang mudah disalahpahami:
/// - [effectiveSendTime] bukan [sendHour]. Yang pertama adalah jam yang
///   benar-benar akan dipakai setelah jam tenang menggesernya.
/// - [shifted] menjelaskan kenapa keduanya berbeda.
class ReminderSettings extends Equatable {
  /// Baru bernilai true setelah pengguna pernah membuat rencana khatam.
  /// Selama false, penawaran pengingat tidak ditampilkan sama sekali.
  final bool offerAvailable;

  final ReminderTier tier;
  final int maxPerDay;
  final String timezone;

  /// Jam kirim pilihan pengguna, 0–23.
  final int sendHour;

  /// Jam kirim yang benar-benar dipakai, format "HH:mm".
  final String effectiveSendTime;

  final bool shifted;
  final QuietHours quietHours;
  final bool remindDuringPause;
  final List<ReminderKindState> kinds;

  const ReminderSettings({
    this.offerAvailable = false,
    this.tier = ReminderTier.free,
    this.maxPerDay = 1,
    this.timezone = 'Asia/Jakarta',
    this.sendHour = 20,
    this.effectiveSendTime = '',
    this.shifted = false,
    this.quietHours = QuietHours.disabled,
    this.remindDuringPause = false,
    this.kinds = const [],
  });

  ReminderKindState? kindState(ReminderKind kind) {
    for (final state in kinds) {
      if (state.kind == kind) return state;
    }
    return null;
  }

  bool isKindActive(ReminderKind kind) => kindState(kind)?.isActive ?? false;

  ReminderSettings copyWith({
    bool? offerAvailable,
    ReminderTier? tier,
    int? maxPerDay,
    String? timezone,
    int? sendHour,
    String? effectiveSendTime,
    bool? shifted,
    QuietHours? quietHours,
    bool? remindDuringPause,
    List<ReminderKindState>? kinds,
  }) {
    return ReminderSettings(
      offerAvailable: offerAvailable ?? this.offerAvailable,
      tier: tier ?? this.tier,
      maxPerDay: maxPerDay ?? this.maxPerDay,
      timezone: timezone ?? this.timezone,
      sendHour: sendHour ?? this.sendHour,
      effectiveSendTime: effectiveSendTime ?? this.effectiveSendTime,
      shifted: shifted ?? this.shifted,
      quietHours: quietHours ?? this.quietHours,
      remindDuringPause: remindDuringPause ?? this.remindDuringPause,
      kinds: kinds ?? this.kinds,
    );
  }

  @override
  List<Object?> get props => [
    offerAvailable,
    tier,
    maxPerDay,
    timezone,
    sendHour,
    effectiveSendTime,
    shifted,
    quietHours,
    remindDuringPause,
    kinds,
  ];
}
