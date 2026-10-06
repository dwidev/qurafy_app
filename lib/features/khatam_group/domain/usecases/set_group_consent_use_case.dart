import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/khatam_group_repository.dart';

/// Parameter set consent (`docs/api-contract.md` §3.20.10).
class SetGroupConsentParams extends Equatable {
  final String groupId;
  final bool visibilityOn;

  const SetGroupConsentParams({
    required this.groupId,
    required this.visibilityOn,
  });

  @override
  List<Object?> get props => [groupId, visibilityOn];
}

@injectable
class SetGroupConsentUseCase extends UseCase<bool, SetGroupConsentParams> {
  final KhatamGroupRepository _repository;

  const SetGroupConsentUseCase(this._repository);

  @override
  Future<bool> processCall(SetGroupConsentParams params) =>
      _repository.setGroupConsent(params.groupId, params.visibilityOn);
}
