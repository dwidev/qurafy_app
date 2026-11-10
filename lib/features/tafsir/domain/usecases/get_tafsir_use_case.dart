import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/tafsir.dart';
import '../repositories/tafsir_repository.dart';

@injectable
class GetTafsirUseCase extends UseCase<List<Tafsir>, GetTafsirParams> {
  final TafsirRepository _repository;

  const GetTafsirUseCase(this._repository);

  @override
  Future<List<Tafsir>> processCall(GetTafsirParams params) {
    return _repository.getTafsir(params.verseKey);
  }
}

class GetTafsirParams extends Equatable {
  /// Kunci ayat, format `surah:ayah` (mis. `2:255`).
  final String verseKey;

  const GetTafsirParams({required this.verseKey});

  @override
  List<Object?> get props => [verseKey];
}
