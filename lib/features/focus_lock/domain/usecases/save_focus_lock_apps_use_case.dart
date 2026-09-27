import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/focus_lock_config.dart';
import '../repositories/focus_lock_repository.dart';

class SaveFocusLockAppsParams extends Equatable {
  final List<String> packages;

  const SaveFocusLockAppsParams(this.packages);

  @override
  List<Object?> get props => [packages];
}

/// Menyimpan pilihan aplikasi dari layar pemilihan Flutter.
///
/// Daftar kosong ditolak di sini, bukan di UI: pilihan kosong sama saja dengan
/// tidak mengunci apa pun, dan config-nya jadi menyesatkan.
@injectable
class SaveFocusLockAppsUseCase
    extends UseCase<FocusLockConfig, SaveFocusLockAppsParams> {
  final FocusLockRepository _repository;

  const SaveFocusLockAppsUseCase(this._repository);

  @override
  Future<FocusLockConfig> processCall(SaveFocusLockAppsParams params) {
    return _repository.savePickedApps(params.packages);
  }
}
