import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_archive_detail.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetKhatamArchiveUseCase extends UseCase<KhatamArchiveDetail, String> {
  const GetKhatamArchiveUseCase(this._repository);

  final KhatamRepository _repository;

  @override
  Future<KhatamArchiveDetail> processCall(String planId) {
    return _repository.getKhatamArchive(planId);
  }
}
