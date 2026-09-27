import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/focus_lock_status.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/focus_lock_repository.dart';

class OpenFocusLockPermissionSettingsParams extends Equatable {
  final FocusLockPermissionSettings settings;

  const OpenFocusLockPermissionSettingsParams(this.settings);

  @override
  List<Object?> get props => [settings];
}

/// Membuka layar Pengaturan Android untuk izin yang belum diberikan.
///
/// Tanpa ini user mentok di layar pemilihan: Android tidak menampilkan dialog
/// izin untuk akses pakai maupun overlay, keduanya hanya bisa dinyalakan di
/// Pengaturan.
@injectable
class OpenFocusLockPermissionSettingsUseCase
    extends UseCase<void, OpenFocusLockPermissionSettingsParams> {
  final FocusLockRepository _repository;

  const OpenFocusLockPermissionSettingsUseCase(this._repository);

  @override
  Future<void> processCall(OpenFocusLockPermissionSettingsParams params) {
    return _repository.openPermissionSettings(params.settings);
  }
}
