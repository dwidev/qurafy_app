import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/juz.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetJuzListUseCase extends UseCase<List<Juz>, NoParams> {
  final QuranRepository _repository;

  const GetJuzListUseCase(this._repository);

  @override
  Future<List<Juz>> processCall(NoParams params) {
    return _repository.getJuzList();
  }
}
