/// Kontrak status perkenalan profil setelah login.
///
/// Flag selesai disimpan per akun (userId) lewat lapisan data; domain hanya
/// mengenal status abstrak ini.
abstract class OnboardingProfileRepository {
  Future<bool> isProfileOnboardingDone(String userId);

  Future<void> markProfileOnboardingDone(String userId);
}
