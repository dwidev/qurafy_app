import '../../domain/entities/notification_preferences.dart';

class NotificationPreferencesModel extends NotificationPreferences {
  const NotificationPreferencesModel({
    super.hikmahEnabled,
    super.hikmahEffectiveSendTime,
    super.pencapaianEnabled,
    super.groupEnabled,
    super.quietHoursEnabled,
    super.quietHoursStartTime,
    super.quietHoursEndTime,
  });

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    final rawQuietHours = json['quietHours'];
    final quietHours = rawQuietHours is Map<String, dynamic>
        ? rawQuietHours
        : const <String, dynamic>{};

    return NotificationPreferencesModel(
      // Default `true`, bukan `false`: mutiara ayat menyala sendiri sejak
      // pemasangan (`BR-NOTIF-10`), dan layar pengaturan yang mengasumsikan
      // mati akan menampilkan keadaan yang salah kepada setiap pengguna baru.
      hikmahEnabled: json['hikmahEnabled'] as bool? ?? true,
      hikmahEffectiveSendTime: json['hikmahEffectiveSendTime'] as String? ?? '',
      pencapaianEnabled: json['pencapaianEnabled'] as bool? ?? true,
      groupEnabled: json['groupEnabled'] as bool? ?? true,
      quietHoursEnabled: quietHours['enabled'] as bool? ?? false,
      quietHoursStartTime: quietHours['startTime'] as String? ?? '',
      quietHoursEndTime: quietHours['endTime'] as String? ?? '',
    );
  }
}
