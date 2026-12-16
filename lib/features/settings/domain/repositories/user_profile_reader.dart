/// Kontrak baca profil pengguna yang aman dipakai lintas fitur tanpa
/// bergantung pada lapisan presentasi settings.
abstract class UserProfileReader {
  String? get gender;

  int get dailyTargetMinutes;
}
