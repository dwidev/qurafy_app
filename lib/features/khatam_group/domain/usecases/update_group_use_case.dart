import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class UpdateGroupUseCase extends UseCase<KhatamGroup, UpdateGroupParams> {
  final KhatamGroupRepository _repository;

  const UpdateGroupUseCase(this._repository);

  /// Menolak nama kosong di klien. Pesan sengaja kosong: presentation
  /// memetakan [ServerException.code] ke copy sesuai bahasa aktif.
  @override
  Future<KhatamGroup> processCall(UpdateGroupParams params) {
    // Server menolak nama kosong bila dikirim; cegah di sini agar pesan konsisten.
    if (params.name != null && params.name!.trim().isEmpty) {
      throw const ServerException(
        message: '',
        code: 'GROUP_NAME_REQUIRED',
        statusCode: 422,
      );
    }
    return _repository.updateGroup(params);
  }
}
