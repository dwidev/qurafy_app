import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/reciter.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetRecitationsUseCase
    extends UseCase<List<Reciter>, GetRecitationsParams> {
  final QuranRepository _repository;

  const GetRecitationsUseCase(this._repository);

  @override
  Future<List<Reciter>> processCall(GetRecitationsParams params) {
    return _repository.getRecitations(
      language: params.language,
      hasAyahAudio: params.hasAyahAudio,
      hasChapterAudio: params.hasChapterAudio,
    );
  }
}

/// Filter daftar qari (`docs/api-contract.md` §2.6). Filter yang `null` tidak
/// dikirim, jadi server mengembalikan semua qari.
class GetRecitationsParams extends Equatable {
  final String language;
  final bool? hasAyahAudio;
  final bool? hasChapterAudio;

  const GetRecitationsParams({
    this.language = 'id',
    this.hasAyahAudio,
    this.hasChapterAudio,
  });

  @override
  List<Object?> get props => [language, hasAyahAudio, hasChapterAudio];
}
