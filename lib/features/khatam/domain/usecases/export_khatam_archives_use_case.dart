import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_repository.dart';

@injectable
class ExportKhatamArchivesUseCase extends UseCase<List<int>, NoParams> {
  const ExportKhatamArchivesUseCase(this._repository);

  final KhatamRepository _repository;

  @override
  Future<List<int>> processCall(NoParams params) {
    return _repository.exportKhatamArchives();
  }
}
