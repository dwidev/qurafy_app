import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../settings/presentation/cubit/user_profile_cubit.dart';
import '../../domain/usecases/is_onboarding_profile_done_use_case.dart';
import '../../domain/usecases/mark_onboarding_profile_done_use_case.dart';
import 'onboarding_profile_state.dart';

/// Gerbang perkenalan profil setelah login.
///
/// Status selesai dibaca dan ditulis lewat usecase (data layer lokal), sedang
/// gender dan target disimpan lewat [UserProfileCubit] yang memakai usecase
/// settings.
@injectable
class OnboardingProfileCubit extends Cubit<OnboardingProfileState> {
  final IsOnboardingProfileDoneUseCase _isDone;
  final MarkOnboardingProfileDoneUseCase _markDone;
  final UserProfileCubit _userProfile;

  OnboardingProfileCubit(this._isDone, this._markDone, this._userProfile)
    : super(const OnboardingProfileState());

  /// Memeriksa apakah onboarding profil sudah pernah diselesaikan.
  Future<bool> checkIsDone() async {
    emit(
      const OnboardingProfileState(status: OnboardingProfileStatus.checking),
    );
    final result = await _isDone(const NoParams());
    if (isClosed) return true;
    return result.fold(
      (_) {
        emit(
          const OnboardingProfileState(
            status: OnboardingProfileStatus.completed,
          ),
        );
        return true;
      },
      (done) {
        emit(
          OnboardingProfileState(
            status: done
                ? OnboardingProfileStatus.completed
                : OnboardingProfileStatus.required,
          ),
        );
        return done;
      },
    );
  }

  /// Menandai onboarding selesai tanpa menyimpan pilihan profil (Lewati).
  Future<void> skipOnboarding() async {
    emit(const OnboardingProfileState(status: OnboardingProfileStatus.saving));
    final result = await _markDone(const NoParams());
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        OnboardingProfileState(
          status: OnboardingProfileStatus.completed,
          saveError: failure.message,
        ),
      ),
      (_) => emit(
        const OnboardingProfileState(status: OnboardingProfileStatus.completed),
      ),
    );
  }

  /// Menandai onboarding selesai lalu menyimpan gender dan target lewat
  /// [UserProfileCubit]. Kegagalan server tidak membatalkan penanda selesai.
  Future<void> saveProfile({
    required String? gender,
    required int dailyTargetMinutes,
    int? haidPeriodLengthDays,
  }) async {
    emit(const OnboardingProfileState(status: OnboardingProfileStatus.saving));
    final markResult = await _markDone(const NoParams());
    final profileResult = await _userProfile.saveProfile(
      gender: gender,
      dailyTargetMinutes: dailyTargetMinutes,
      haidPeriodLengthDays: haidPeriodLengthDays,
    );
    if (isClosed) return;
    String? error;
    markResult.fold((failure) => error = failure.message, (_) {});
    profileResult.fold((failure) => error ??= failure.message, (_) {});
    emit(
      OnboardingProfileState(
        status: OnboardingProfileStatus.completed,
        saveError: error,
      ),
    );
  }
}
