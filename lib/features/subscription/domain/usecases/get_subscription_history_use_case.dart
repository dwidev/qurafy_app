import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/subscription_history_entry.dart';
import '../repositories/subscription_repository.dart';

class GetSubscriptionHistoryParams extends Equatable {
  final int limit;

  const GetSubscriptionHistoryParams({this.limit = 20});

  @override
  List<Object?> get props => [limit];
}

/// Riwayat langganan untuk layar Kelola Langganan.
///
/// Server sudah mengirim terbaru lebih dulu; urutan diulang di sini supaya
/// tampilan tidak bergantung pada satu detail kontrak.
@injectable
class GetSubscriptionHistoryUseCase
    extends
        UseCase<List<SubscriptionHistoryEntry>, GetSubscriptionHistoryParams> {
  final SubscriptionRepository _repository;

  const GetSubscriptionHistoryUseCase(this._repository);

  @override
  Future<List<SubscriptionHistoryEntry>> processCall(
    GetSubscriptionHistoryParams params,
  ) async {
    final entries = await _repository.getHistory(limit: params.limit);
    return [...entries]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }
}
