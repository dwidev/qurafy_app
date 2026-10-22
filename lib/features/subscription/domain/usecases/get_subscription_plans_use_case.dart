import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/subscription_plan.dart';
import '../repositories/subscription_repository.dart';

@injectable
class GetSubscriptionPlansUseCase
    extends UseCase<List<SubscriptionPlan>, NoParams> {
  final SubscriptionRepository _repository;

  const GetSubscriptionPlansUseCase(this._repository);

  @override
  Future<List<SubscriptionPlan>> processCall(NoParams params) async {
    final plans = await _repository.getPlans();

    // Urutan tampil adalah aturan data (`sortOrder` dari server), jadi
    // diterapkan di sini — bukan di widget.
    final sorted = [...plans]
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        // `sortOrder` bisa kembar bila server salah isi; `id` menjaga hasil
        // tetap deterministik, bukan acak antar build.
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });

    return List.unmodifiable(sorted);
  }
}
