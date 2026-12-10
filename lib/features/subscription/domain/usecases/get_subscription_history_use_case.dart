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
/// Urutan server dipertahankan: `current` lebih dulu, lalu peristiwa terbaru.
/// Tidak ada sort tanggal di klien karena `current` memakai tanggal mulai
/// langganan, sehingga sort akan mendorongnya ke bawah.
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
    // Pengaman bila server mengirim `current` di tengah: pin ke depan tanpa
    // mengubah urutan relatif entri lain.
    return [
      ...entries.where((e) => e.type == SubscriptionHistoryType.current),
      ...entries.where((e) => e.type != SubscriptionHistoryType.current),
    ];
  }
}
