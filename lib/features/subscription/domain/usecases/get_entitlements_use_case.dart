import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/entitlement.dart';
import '../repositories/subscription_repository.dart';

@injectable
class GetEntitlementsUseCase extends UseCase<Entitlement, NoParams> {
  final SubscriptionRepository _repository;

  const GetEntitlementsUseCase(this._repository);

  @override
  Future<Entitlement> processCall(NoParams params) {
    return _repository.getEntitlements();
  }
}
