import 'package:injectable/injectable.dart';

import '../../domain/repositories/onboarding_profile_repository.dart';
import '../datasources/onboarding_profile_local_data_source.dart';

@LazySingleton(as: OnboardingProfileRepository)
class OnboardingProfileRepositoryImpl implements OnboardingProfileRepository {
  final OnboardingProfileLocalDataSource _localDataSource;

  const OnboardingProfileRepositoryImpl(this._localDataSource);

  @override
  Future<bool> isProfileOnboardingDone() => _localDataSource.readDone();

  @override
  Future<void> markProfileOnboardingDone() => _localDataSource.writeDone();
}
