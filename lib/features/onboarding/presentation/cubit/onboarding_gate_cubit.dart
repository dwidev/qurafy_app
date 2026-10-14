import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../data/datasources/location_onboarding_local_data_source.dart';
import '../../domain/usecases/should_show_location_permission_use_case.dart';
import 'onboarding_gate_state.dart';

/// Memutuskan tujuan setelah autentikasi: halaman izin lokasi (bila onboarding
/// belum selesai) atau dashboard.
///
/// Semua pembacaan use case/data source terjadi di dalam cubit — lapisan
/// presentasi hanya memanggil [resolve] dan [complete].
@injectable
class OnboardingGateCubit extends Cubit<OnboardingGateState> {
  final ShouldShowLocationPermissionUseCase _shouldShow;
  final LocationOnboardingLocalDataSource _localDataSource;

  OnboardingGateCubit(this._shouldShow, this._localDataSource)
    : super(const OnboardingGateInitial());

  Future<void> resolve() async {
    final result = await _shouldShow(const NoParams());
    final shouldShow = result.getOrElse((_) => false);
    emit(OnboardingGateResolved(showLocationPermission: shouldShow));
  }

  /// Menandai onboarding lokasi selesai (dipanggil saat halaman izin selesai).
  Future<void> complete() async {
    await _localDataSource.markDone();
  }
}
