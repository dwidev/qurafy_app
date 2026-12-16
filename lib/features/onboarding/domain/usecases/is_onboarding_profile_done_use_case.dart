import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../repositories/onboarding_profile_repository.dart';

@injectable
class IsOnboardingProfileDoneUseCase extends UseCase<bool, NoParams> {
  final OnboardingProfileRepository _repository;
  final GetCurrentUserUseCase _getCurrentUser;

  const IsOnboardingProfileDoneUseCase(
    this._repository,
    this._getCurrentUser,
  );

  @override
  Future<bool> processCall(NoParams params) async {
    final result = await _getCurrentUser(const NoParams());
    final userId = result.fold((_) => null, (user) => user?.id);
    if (userId == null || userId.isEmpty) return false;
    return _repository.isProfileOnboardingDone(userId);
  }
}
