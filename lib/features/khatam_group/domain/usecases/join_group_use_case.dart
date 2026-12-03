import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class JoinGroupUseCase extends UseCase<JoinGroupResult, JoinGroupParams> {
  final KhatamGroupRepository _repository;

  const JoinGroupUseCase(this._repository);

  /// Menolak kode kosong di klien. Pesan sengaja kosong: presentation
  /// memetakan [ServerException.code] ke copy sesuai bahasa aktif.
  @override
  Future<JoinGroupResult> processCall(JoinGroupParams params) {
    final code = params.code.trim();
    if (code.isEmpty) {
      throw const ServerException(
        message: '',
        code: 'INVITE_CODE_NOT_FOUND',
        statusCode: 404,
      );
    }
    return _repository.joinGroup(
      JoinGroupParams(
        code: code,
        personalPlanAction: params.personalPlanAction,
      ),
    );
  }
}
