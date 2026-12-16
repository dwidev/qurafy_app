import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/network/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/entities/user_settings.dart';
import '../../domain/repositories/user_profile_reader.dart';
import '../../domain/usecases/get_settings_use_case.dart';
import '../../domain/usecases/update_settings_use_case.dart';

/// State profil ringkas (gender dan target menit harian) yang dibaca lintas
/// fitur, serta pintu simpan profil lewat usecase settings.
@lazySingleton
class UserProfileCubit extends Cubit<UserProfile> implements UserProfileReader {
  final GetSettingsUseCase _getSettings;
  final UpdateSettingsUseCase _updateSettings;

  UserProfileCubit(this._getSettings, this._updateSettings)
    : super(const UserProfile());

  @override
  String? get gender => state.gender;

  @override
  int get dailyTargetMinutes => state.dailyTargetMinutes;

  /// Menyegarkan state dari settings yang baru dimuat atau disimpan. Respons
  /// server yang belum punya kedua field tidak menimpa profil lokal.
  void applyFromSettings(UserSettings settings) {
    if (settings.gender == null && settings.dailyTargetMinutes == null) return;
    final next = UserProfile(
      gender: settings.gender,
      dailyTargetMinutes:
          settings.dailyTargetMinutes ?? state.dailyTargetMinutes,
    );
    if (next == state) return;
    emit(next);
  }

  /// Logout / ganti akun: buang profil pengguna sebelumnya dari memori agar
  /// akun berikutnya tidak membawa gender/target (dan flag turunannya).
  void reset() {
    if (state == const UserProfile()) return;
    emit(const UserProfile());
  }

  /// Menyimpan gender dan target ke server lewat usecase settings. State
  /// dioptimalkan lebih dulu supaya efek profil (mis. Jumat) langsung berlaku
  /// tanpa menunggu jaringan.
  Future<Either<Failure, UserProfile>> saveProfile({
    required String? gender,
    required int dailyTargetMinutes,
    int? haidPeriodLengthDays,
    bool markOnboardingCompleted = false,
  }) async {
    final optimistic = UserProfile(
      gender: gender,
      dailyTargetMinutes: dailyTargetMinutes,
    );
    if (optimistic != state) emit(optimistic);

    final currentResult = await _getSettings(const NoParams());
    return currentResult.fold<Future<Either<Failure, UserProfile>>>(
      (failure) async => Left(failure),
      (current) async {
        final updated = current.copyWith(
          gender: gender,
          clearGender: gender == null,
          dailyTargetMinutes: dailyTargetMinutes,
          haidEnabled: gender == 'female',
          periodLengthDays: haidPeriodLengthDays?.clamp(3, 10),
          profileOnboardingCompleted: markOnboardingCompleted ? true : null,
        );
        final result = await _updateSettings(updated);
        return result.fold(
          (failure) => Left(failure),
          (_) => Right(optimistic),
        );
      },
    );
  }
}
