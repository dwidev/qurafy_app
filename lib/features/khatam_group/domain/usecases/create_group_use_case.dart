import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_group.dart';
import '../repositories/khatam_group_repository.dart';

@injectable
class CreateGroupUseCase extends UseCase<KhatamGroup, CreateGroupParams> {
  final KhatamGroupRepository _repository;

  const CreateGroupUseCase(this._repository);

  /// Menolak input klien sebelum request. Pesan sengaja kosong: presentation
  /// memetakan [ServerException.code] ke copy sesuai bahasa aktif.
  @override
  Future<KhatamGroup> processCall(CreateGroupParams params) {
    if (params.name.trim().isEmpty) {
      throw const ServerException(
        message: '',
        code: 'GROUP_NAME_REQUIRED',
        statusCode: 422,
      );
    }
    if (params.targetDate.trim().isEmpty) {
      throw const ServerException(
        message: '',
        code: 'GROUP_TARGET_DATE_INVALID',
        statusCode: 422,
      );
    }
    final startJuz = params.startJuz;
    final startSurah = params.startSurah;
    if ((startJuz != null && startSurah != null) ||
        (startJuz != null && (startJuz < 1 || startJuz > 29)) ||
        (startSurah != null && (startSurah < 1 || startSurah > 78))) {
      throw const ServerException(
        message: '',
        code: 'GROUP_RANGE_INVALID',
        statusCode: 422,
      );
    }
    return _repository.createGroup(params);
  }
}
