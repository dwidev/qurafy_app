import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/mushaf_page.dart';
import '../repositories/quran_repository.dart';

@injectable
class GetMushafPageUseCase extends UseCase<MushafPage, GetMushafPageParams> {
  final QuranRepository _repository;

  const GetMushafPageUseCase(this._repository);

  @override
  Future<MushafPage> processCall(GetMushafPageParams params) {
    if (params.page < 1 || params.page > 604) {
      throw const ServerException(
        message: 'Nomor halaman harus antara 1 dan 604.',
        code: 'INVALID_REQUEST',
        statusCode: 400,
      );
    }
    return _repository.getMushafPage(
      params.page,
      recitationId: params.recitationId,
    );
  }
}

class GetMushafPageParams extends Equatable {
  final int page;
  final int? recitationId;

  const GetMushafPageParams({required this.page, this.recitationId});

  @override
  List<Object?> get props => [page, recitationId];
}
