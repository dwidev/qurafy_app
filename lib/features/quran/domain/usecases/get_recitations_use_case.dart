import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reciter.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetRecitationsUseCase extends UseCase<List<Reciter>, String> {
  final QuranRepository _repository;

  const GetRecitationsUseCase(this._repository);

  @override
  Future<List<Reciter>> processCall(String language) {
    return _repository.getRecitations(language: language);
  }
}
