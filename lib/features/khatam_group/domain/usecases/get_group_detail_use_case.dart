import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class GetGroupDetailUseCase extends UseCase<GroupDetail, String> {
  final KhatamGroupRepository _repository;

  const GetGroupDetailUseCase(this._repository);

  @override
  Future<GroupDetail> processCall(String groupId) {
    if (groupId.trim().isEmpty) {
      throw const ServerException(
        message: 'Grup tidak ditemukan.',
        code: 'GROUP_NOT_FOUND',
        statusCode: 404,
      );
    }
    return _repository.getGroupDetail(groupId);
  }
}
