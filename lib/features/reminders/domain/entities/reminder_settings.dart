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

  /// `true` bila [sendHour] berbeda dari default server. Mengubah jam kirim
  /// memerlukan Pro (`422 REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED`).
  final bool sendHourIsCustom;

  /// Jam terpisah khusus pengingat `behind` (jaring pengaman saat bacaan hari
  /// ini belum dibaca setelah jam kirim harian lewat). Wajib lebih besar dari
  /// [sendHour] dan bersifat Pro. Server selalu mengirimnya sebagai angka.
  final int? behindSendHour;

  /// `true` bila [behindSendHour] adalah pilihan pengguna (bukan fallback
  /// default `sendHour + 2`).
  final bool behindSendHourIsCustom;

  /// Jam kirim yang benar-benar dipakai, format "HH:mm".
  final String effectiveSendTime;

  final bool shifted;
  final QuietHours quietHours;
  final List<ReminderKindState> kinds;

  const ReminderSettings({
    this.offerAvailable = false,
    this.tier = ReminderTier.free,
    this.maxPerDay = 1,
    this.timezone = 'Asia/Jakarta',
    this.sendHour = 20,
    this.sendHourIsCustom = false,
    this.behindSendHour,
    this.behindSendHourIsCustom = false,
    this.effectiveSendTime = '',
    this.shifted = false,
    this.quietHours = QuietHours.disabled,
    this.kinds = const [],
  });

  ReminderKindState? kindState(ReminderKind kind) {
    for (final state in kinds) {
      if (state.kind == kind) return state;
    }
    return null;
  }

  bool isKindActive(ReminderKind kind) => kindState(kind)?.isActive ?? false;

  /// Apakah pengguna Free yang memiliki jam custom (harus upgrade untuk ubah).
  bool get isFreeWithCustomSendHour =>
      tier == ReminderTier.free && sendHourIsCustom;

  ReminderSettings copyWith({
    bool? offerAvailable,
    ReminderTier? tier,
    int? maxPerDay,
    String? timezone,
    int? sendHour,
    bool? sendHourIsCustom,
    int? behindSendHour,
    bool? behindSendHourIsCustom,
    String? effectiveSendTime,
    bool? shifted,
    QuietHours? quietHours,
    List<ReminderKindState>? kinds,
  }) {
    return ReminderSettings(
      offerAvailable: offerAvailable ?? this.offerAvailable,
      tier: tier ?? this.tier,
      maxPerDay: maxPerDay ?? this.maxPerDay,
      timezone: timezone ?? this.timezone,
      sendHour: sendHour ?? this.sendHour,
      sendHourIsCustom: sendHourIsCustom ?? this.sendHourIsCustom,
      behindSendHour: behindSendHour ?? this.behindSendHour,
      behindSendHourIsCustom:
          behindSendHourIsCustom ?? this.behindSendHourIsCustom,
      effectiveSendTime: effectiveSendTime ?? this.effectiveSendTime,
      shifted: shifted ?? this.shifted,
      quietHours: quietHours ?? this.quietHours,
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
    sendHourIsCustom,
    behindSendHour,
    behindSendHourIsCustom,
    effectiveSendTime,
    shifted,
    quietHours,
    kinds,
  ];
}
