import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/quran_repository.dart';

/// Mengambil URL audio satu ayat untuk qari tertentu.
@injectable
class GetAyahAudioUrlUseCase
    extends UseCase<String?, GetAyahAudioUrlParams> {
  final QuranRepository _repository;

  const GetAyahAudioUrlUseCase(this._repository);

  @override
  Future<String?> processCall(GetAyahAudioUrlParams params) {
    return _repository.getAyahAudioUrl(params.recitationId, params.verseKey);
  }
}

class GetAyahAudioUrlParams extends Equatable {
  final int recitationId;
  final String verseKey;

  const GetAyahAudioUrlParams({
    required this.recitationId,
    required this.verseKey,
  });

  @override
  List<Object?> get props => [recitationId, verseKey];
}
