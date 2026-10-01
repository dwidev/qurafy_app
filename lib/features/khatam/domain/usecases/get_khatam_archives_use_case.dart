import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/khatam_archive_pagination.dart';
import '../repositories/khatam_repository.dart';

class GetKhatamArchivesParams extends Equatable {
  const GetKhatamArchivesParams({this.page = 1, this.limit = 10});

  final int page;
  final int limit;

  @override
  List<Object?> get props => [page, limit];
}

@injectable
class GetKhatamArchivesUseCase
    extends UseCase<KhatamArchivePagination, GetKhatamArchivesParams> {
  const GetKhatamArchivesUseCase(this._repository);

  final KhatamRepository _repository;

  @override
  Future<KhatamArchivePagination> processCall(GetKhatamArchivesParams params) {
    return _repository.getKhatamArchives(
      page: params.page,
      limit: params.limit,
    );
  }
}
