/// Kontrak status perkenalan profil setelah login.
///
/// Status disimpan di server per akun lewat settings; domain hanya mengenal
/// kontrak abstrak ini.
abstract class OnboardingProfileRepository {
  Future<bool> isProfileOnboardingDone();

  Future<void> markProfileOnboardingDone();
}
