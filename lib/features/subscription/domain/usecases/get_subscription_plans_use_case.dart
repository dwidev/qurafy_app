import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/subscription_plan.dart';
import '../repositories/subscription_repository.dart';

@injectable
class GetSubscriptionPlansUseCase
    extends UseCase<List<SubscriptionPlan>, NoParams> {
  final SubscriptionRepository _repository;

  const GetSubscriptionPlansUseCase(this._repository);

  /// Mengambil katalog paket dan mengembalikannya dalam urutan tampil.
  ///
  /// Urutan adalah aturan data (`sortOrder` dari server), jadi diterapkan di
  /// sini — bukan di widget. `sortOrder` bisa kembar bila server salah isi,
  /// sehingga `id` dipakai sebagai pemecah seri agar hasilnya deterministik dan
  /// tidak berubah acak antar build.
  @override
  Future<List<SubscriptionPlan>> processCall(NoParams params) async {
    final plans = await _repository.getPlans();

    final sorted = [...plans]
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });

    return List.unmodifiable(sorted);
  }
}
