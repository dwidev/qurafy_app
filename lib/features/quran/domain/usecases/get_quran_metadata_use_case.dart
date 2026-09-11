import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/quran_metadata.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetQuranMetadataUseCase extends UseCase<QuranMetadata, NoParams> {
  final QuranRepository _repository;

  const GetQuranMetadataUseCase(this._repository);

  @override
  Future<QuranMetadata> processCall(NoParams params) {
    return _repository.getMetadata();
  }
}
