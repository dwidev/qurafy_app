import 'package:equatable/equatable.dart';

/// Preferensi pemberitahuan sistem, bentuknya persis payload
/// `GET /api/v1/notifications/preferences` (`docs/api-contract.md` §5.5).
///
/// Dua hal yang mudah disalahpahami:
///
/// - [hikmahEnabled] berdefault `true`: mutiara ayat menyala sendiri sejak
///   pemasangan, berbeda dari pengingat (`BR-NOTIF-10`). Layar pengaturan
///   menampilkan keadaan server, bukan mengasumsikan mati.
/// - [hikmahEffectiveSendTime] bukan [hikmahSendHour]. Yang pertama adalah jam
///   yang benar-benar akan dipakai setelah jam tenang menggesernya.
///
/// Jam tenang hanya disimpan sebagai tampilan: ia milik pengaturan pengingat
/// dan tidak pernah diubah dari layar ini, jadi entitasnya tidak perlu ikut
/// dipinjam dari fitur reminders.
class NotificationPreferences extends Equatable {
  final bool hikmahEnabled;

  /// Jam kirim pilihan pengguna, 0–23.
  final int hikmahSendHour;

  /// Jam kirim yang benar-benar dipakai, format "HH:mm".
  final String hikmahEffectiveSendTime;

  final bool pencapaianEnabled;

  final bool quietHoursEnabled;
  final String quietHoursStartTime;
  final String quietHoursEndTime;

  const NotificationPreferences({
    this.hikmahEnabled = true,
    this.hikmahSendHour = 5,
    this.hikmahEffectiveSendTime = '',
    this.pencapaianEnabled = true,
    this.quietHoursEnabled = false,
    this.quietHoursStartTime = '',
    this.quietHoursEndTime = '',
  });

  /// Apakah jam kirim bergeser karena jam tenang.
  bool get hikmahShifted =>
      hikmahEffectiveSendTime.isNotEmpty &&
      hikmahEffectiveSendTime !=
          '${hikmahSendHour.clamp(0, 23).toString().padLeft(2, '0')}:00';

  /// Apakah jam tenang punya rentang yang bisa ditampilkan.
  bool get hasQuietHoursWindow =>
      quietHoursEnabled &&
      quietHoursStartTime.isNotEmpty &&
      quietHoursEndTime.isNotEmpty;

  NotificationPreferences copyWith({
    bool? hikmahEnabled,
    int? hikmahSendHour,
    String? hikmahEffectiveSendTime,
    bool? pencapaianEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStartTime,
    String? quietHoursEndTime,
  }) {
    return NotificationPreferences(
      hikmahEnabled: hikmahEnabled ?? this.hikmahEnabled,
      hikmahSendHour: hikmahSendHour ?? this.hikmahSendHour,
      hikmahEffectiveSendTime:
          hikmahEffectiveSendTime ?? this.hikmahEffectiveSendTime,
      pencapaianEnabled: pencapaianEnabled ?? this.pencapaianEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStartTime: quietHoursStartTime ?? this.quietHoursStartTime,
      quietHoursEndTime: quietHoursEndTime ?? this.quietHoursEndTime,
    );
  }

  @override
  List<Object?> get props => [
    hikmahEnabled,
    hikmahSendHour,
    hikmahEffectiveSendTime,
    pencapaianEnabled,
    quietHoursEnabled,
    quietHoursStartTime,
    quietHoursEndTime,
  ];
}
