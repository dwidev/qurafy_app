import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../khatam/domain/usecases/get_schedule_share_summary_use_case.dart';
import '../../domain/entities/share_card_session_reference.dart';
import '../share_card_session_mapper.dart';
import 'share_card_session_state.dart';

/// Memuat ringkasan satu jadwal/porsi untuk kartu bagikan.
///
/// Satu-satunya jalan UI ke endpoint share summary (§3.19 / §3.20.23); halaman
/// hanya mengirim referensi id, bukan angka capaian yang bisa belum final.
@injectable
class ShareCardSessionCubit extends Cubit<ShareCardSessionState> {
  final GetScheduleShareSummaryUseCase _getSummary;

  ShareCardSessionCubit(this._getSummary)
    : super(const ShareCardSessionLoading());

  Future<void> load(
    ShareCardSessionReference reference,
    AppLocalizations l10n,
  ) async {
    emit(const ShareCardSessionLoading());

    final params = switch (reference) {
      ShareCardScheduleReference(:final scheduleId) =>
        GetScheduleShareSummaryParams.personal(scheduleId: scheduleId),
      ShareCardRelayReference(:final groupId, :final slotId) =>
        GetScheduleShareSummaryParams.group(groupId: groupId, slotId: slotId),
    };

    final result = await _getSummary(params);
    result.fold(
      (failure) => emit(ShareCardSessionFailed(failure.message)),
      (summary) => emit(
        ShareCardSessionLoaded(shareCardSessionFromSummary(summary, l10n)),
      ),
    );
  }
}
