import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/onboarding_profile_repository.dart';

@injectable
class MarkOnboardingProfileDoneUseCase extends UseCase<void, NoParams> {
  final OnboardingProfileRepository _repository;

  const MarkOnboardingProfileDoneUseCase(this._repository);

  @override
  Future<void> processCall(NoParams params) {
    return _repository.markProfileOnboardingDone();
  }
}
