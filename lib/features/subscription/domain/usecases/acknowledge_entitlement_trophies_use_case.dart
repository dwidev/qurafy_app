import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../repositories/subscription_repository.dart';

class AcknowledgeEntitlementTrophiesParams extends Equatable {
  final List<String> codes;

  const AcknowledgeEntitlementTrophiesParams(this.codes);

  @override
  List<Object?> get props => [codes];
}

/// Mengosongkan lencana yang sudah ditampilkan dari antrean server.
///
/// Idempoten; kode yang tidak dikenal klien tetap dikirim supaya antrean tidak
/// menyisakan entri yang tak pernah bisa dirender.
@injectable
class AcknowledgeEntitlementTrophiesUseCase
    extends UseCase<void, AcknowledgeEntitlementTrophiesParams> {
  final SubscriptionRepository _repository;

  const AcknowledgeEntitlementTrophiesUseCase(this._repository);

  @override
  Future<void> processCall(AcknowledgeEntitlementTrophiesParams params) {
    if (params.codes.isEmpty) return Future<void>.value();
    return _repository.acknowledgeEntitlementTrophies(params.codes);
  }
}
