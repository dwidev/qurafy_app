import 'package:equatable/equatable.dart';

/// Profil ringkas pengguna untuk pembaca lintas fitur.
class UserProfile extends Equatable {
  final String? gender;
  final int dailyTargetMinutes;

  const UserProfile({this.gender, this.dailyTargetMinutes = 20});

  @override
  List<Object?> get props => [gender, dailyTargetMinutes];
}
