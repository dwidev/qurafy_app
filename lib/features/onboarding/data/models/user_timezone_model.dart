import '../../domain/entities/user_timezone.dart';

class UserTimezoneModel extends UserTimezone {
  const UserTimezoneModel({required super.userId, required super.timezone});

  factory UserTimezoneModel.fromJson(Map<String, dynamic> json) {
    return UserTimezoneModel(
      userId: json['userId'] as String? ?? '',
      timezone: json['timezone'] as String? ?? 'Asia/Jakarta',
    );
  }
}
