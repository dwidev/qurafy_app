/// Kontrak status perkenalan profil setelah login.
///
/// Implementasi menyimpan flag selesai di preferensi lokal lewat lapisan data;
/// domain hanya mengenal status abstrak ini.
abstract class OnboardingProfileRepository {
  Future<bool> isProfileOnboardingDone();

  Future<void> markProfileOnboardingDone();
}
