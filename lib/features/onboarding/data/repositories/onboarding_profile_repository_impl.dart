import 'package:injectable/injectable.dart';

import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/repositories/onboarding_profile_repository.dart';

@LazySingleton(as: OnboardingProfileRepository)
class OnboardingProfileRepositoryImpl implements OnboardingProfileRepository {
  final SettingsRepository _settingsRepository;

  const OnboardingProfileRepositoryImpl(this._settingsRepository);

  @override
  Future<bool> isProfileOnboardingDone() async {
    final settings = await _settingsRepository.getSettings();
    return settings.profileOnboardingCompleted;
  }

  @override
  Future<void> markProfileOnboardingDone() async {
    final settings = await _settingsRepository.getSettings();
    if (settings.profileOnboardingCompleted) return;
    await _settingsRepository.updateSettings(
      settings.copyWith(profileOnboardingCompleted: true),
    );
  }
}
