import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/group_user.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter cari pengguna (`docs/api-contract.md` §3.20.13).
class SearchGroupUsersParams extends Equatable {
  final String query;
  final Set<String> excludeIds;

  const SearchGroupUsersParams({
    required this.query,
    this.excludeIds = const {},
  });

  @override
  List<Object?> get props => [query, excludeIds];
}

@injectable
class SearchGroupUsersUseCase
    extends UseCase<List<GroupUser>, SearchGroupUsersParams> {
  final KhatamGroupRepository _repository;

  const SearchGroupUsersUseCase(this._repository);

  @override
  Future<List<GroupUser>> processCall(SearchGroupUsersParams params) {
    // Kueri kosong → klien menampilkan ajakan mengetik, bukan seluruh direktori.
    if (params.query.trim().isEmpty) {
      return Future.value(const <GroupUser>[]);
    }
    return _repository.searchGroupUsers(
      params.query,
      excludeIds: params.excludeIds,
    );
  }
}
