import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../data/datasources/location_onboarding_local_data_source.dart';

/// Menentukan apakah halaman izin lokasi perlu ditampilkan.
///
/// Halaman hanya perlu muncul sekali untuk pengguna yang benar-benar baru
/// (fresh install): bila flag onboarding lokasi belum pernah diset, kembalikan
/// `true`.
@injectable
class ShouldShowLocationPermissionUseCase extends UseCase<bool, NoParams> {
  final LocationOnboardingLocalDataSource _dataSource;

  const ShouldShowLocationPermissionUseCase(this._dataSource);

  @override
  Future<bool> processCall(NoParams params) {
    return _dataSource.isDone().then((done) => !done);
  }
}
