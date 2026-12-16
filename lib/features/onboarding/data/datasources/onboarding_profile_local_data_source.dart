import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_preference_store.dart';

abstract class OnboardingProfileLocalDataSource {
  Future<bool> readDone(String userId);

  Future<void> writeDone(String userId);
}

@LazySingleton(as: OnboardingProfileLocalDataSource)
class OnboardingProfileLocalDataSourceImpl
    implements OnboardingProfileLocalDataSource {
  /// Flag selesai per akun, bukan per perangkat.
  static String doneKeyFor(String userId) => 'onboarding_profile_done_$userId';

  final QurafyPreferenceStore _prefs;

  const OnboardingProfileLocalDataSourceImpl(this._prefs);

  @override
  Future<bool> readDone(String userId) async {
    if (userId.isEmpty) return false;
    return _prefs.read<bool>(doneKeyFor(userId)) ?? false;
  }

  @override
  Future<void> writeDone(String userId) async {
    if (userId.isEmpty) return;
    await _prefs.write<bool>(doneKeyFor(userId), true);
  }
}
