import 'package:equatable/equatable.dart';

/// Preferensi pemberitahuan sistem, bentuknya persis payload
/// `GET /api/v1/notifications/preferences` (`docs/api-contract.md` §5.5).
///
/// Dua hal yang mudah disalahpahami:
///
/// - [hikmahEnabled] berdefault `true`: mutiara ayat menyala sendiri sejak
///   pemasangan, berbeda dari pengingat (`BR-NOTIF-10`). Layar pengaturan
///   menampilkan keadaan server, bukan mengasumsikan mati.
/// - [hikmahEffectiveSendTime] bukan jam tetap [hikmahSendTime]: yang pertama
///   adalah jam yang benar-benar akan dipakai setelah jam tenang menggesernya.
///
/// Jam kirim mutiara ayat tetap untuk semua pengguna ([hikmahSendTime]), bukan
/// pilihan per pengguna. Jam tenang hanya disimpan sebagai tampilan: ia milik
/// pengaturan pengingat dan tidak pernah diubah dari layar ini, jadi entitasnya
/// tidak perlu ikut dipinjam dari fitur reminders.
class NotificationPreferences extends Equatable {
  /// Jam kirim mutiara ayat, sama untuk semua pengguna (05:00 waktu lokal).
  static const String hikmahSendTime = '05:00';

  final bool hikmahEnabled;

  /// Jam kirim yang benar-benar dipakai, format "HH:mm".
  final String hikmahEffectiveSendTime;

  final bool pencapaianEnabled;

  /// Sakelar seluruh kategori `kelompok` sekaligus (`docs/api-contract.md`
  /// §5.5, `BR-NOTIF-14`). Bawaan `true` untuk semua tier — mematikannya hanya
  /// mematikan kabar kelompok, bukan pengingat bacaan pribadi.
  final bool groupEnabled;

  final bool quietHoursEnabled;
  final String quietHoursStartTime;
  final String quietHoursEndTime;

  const NotificationPreferences({
    this.hikmahEnabled = true,
    this.hikmahEffectiveSendTime = '',
    this.pencapaianEnabled = true,
    this.groupEnabled = true,
    this.quietHoursEnabled = false,
    this.quietHoursStartTime = '',
    this.quietHoursEndTime = '',
  });

  /// Apakah jam kirim bergeser karena jam tenang.
  bool get hikmahShifted =>
      hikmahEffectiveSendTime.isNotEmpty &&
      hikmahEffectiveSendTime != hikmahSendTime;

  /// Apakah jam tenang punya rentang yang bisa ditampilkan.
  bool get hasQuietHoursWindow =>
      quietHoursEnabled &&
      quietHoursStartTime.isNotEmpty &&
      quietHoursEndTime.isNotEmpty;

  NotificationPreferences copyWith({
    bool? hikmahEnabled,
    String? hikmahEffectiveSendTime,
    bool? pencapaianEnabled,
    bool? groupEnabled,
    bool? quietHoursEnabled,
    String? quietHoursStartTime,
    String? quietHoursEndTime,
  }) {
    return NotificationPreferences(
      hikmahEnabled: hikmahEnabled ?? this.hikmahEnabled,
      hikmahEffectiveSendTime:
          hikmahEffectiveSendTime ?? this.hikmahEffectiveSendTime,
      pencapaianEnabled: pencapaianEnabled ?? this.pencapaianEnabled,
      groupEnabled: groupEnabled ?? this.groupEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStartTime: quietHoursStartTime ?? this.quietHoursStartTime,
      quietHoursEndTime: quietHoursEndTime ?? this.quietHoursEndTime,
    );
  }

  @override
  List<Object?> get props => [
    hikmahEnabled,
    hikmahEffectiveSendTime,
    pencapaianEnabled,
    groupEnabled,
    quietHoursEnabled,
    quietHoursStartTime,
    quietHoursEndTime,
  ];
}
