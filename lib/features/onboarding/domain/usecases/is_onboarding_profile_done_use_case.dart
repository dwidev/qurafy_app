import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/onboarding_profile_repository.dart';

@injectable
class IsOnboardingProfileDoneUseCase extends UseCase<bool, NoParams> {
  final OnboardingProfileRepository _repository;

  const IsOnboardingProfileDoneUseCase(this._repository);

  @override
  Future<bool> processCall(NoParams params) {
    return _repository.isProfileOnboardingDone();
  }
}
