import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_preference_store.dart';

abstract class OnboardingProfileLocalDataSource {
  Future<bool> readDone();

  Future<void> writeDone();
}

@LazySingleton(as: OnboardingProfileLocalDataSource)
class OnboardingProfileLocalDataSourceImpl
    implements OnboardingProfileLocalDataSource {
  static const String doneKey = 'onboarding_profile_done';

  final QurafyPreferenceStore _prefs;

  const OnboardingProfileLocalDataSourceImpl(this._prefs);

  @override
  Future<bool> readDone() async => _prefs.read<bool>(doneKey) ?? false;

  @override
  Future<void> writeDone() => _prefs.write<bool>(doneKey, true);
}
