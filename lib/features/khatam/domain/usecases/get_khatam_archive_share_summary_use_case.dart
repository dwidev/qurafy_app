import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_archive_share_summary.dart';
import '../repositories/khatam_repository.dart';

@injectable
class GetKhatamArchiveShareSummaryUseCase
    extends UseCase<KhatamArchiveShareSummary, String> {
  const GetKhatamArchiveShareSummaryUseCase(this._repository);

  final KhatamRepository _repository;

  @override
  Future<KhatamArchiveShareSummary> processCall(String planId) {
    return _repository.getKhatamArchiveShareSummary(planId);
  }
}
