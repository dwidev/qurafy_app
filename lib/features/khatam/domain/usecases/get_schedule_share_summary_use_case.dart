import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../khatam_group/domain/repositories/khatam_group_repository.dart';
import '../entities/khatam_schedule_share_summary.dart';
import '../repositories/khatam_repository.dart';

/// Sasaran ringkasan untuk kartu bagikan: jadwal Khatam personal atau porsi
/// Khatam Bareng.
///
/// Endpoint kedua fitur berbeda (§3.19 dan §3.20.23), tetapi hasilnya memakai
/// satu entity [KhatamScheduleShareSummary] — jadi halaman kartu cukup membawa
/// satu referensi dan tidak peduli asal datanya.
class GetScheduleShareSummaryParams extends Equatable {
  final String? scheduleId;
  final String? groupId;
  final String? slotId;

  const GetScheduleShareSummaryParams.personal({required this.scheduleId})
    : groupId = null,
      slotId = null;

  const GetScheduleShareSummaryParams.group({
    required this.groupId,
    required this.slotId,
  }) : scheduleId = null;

  @override
  List<Object?> get props => [scheduleId, groupId, slotId];
}

/// Mengambil ringkasan satu jadwal/porsi untuk kartu bagikan.
///
/// Dipanggil setelah jadwal selesai dibaca: pembaca hanya membawa id, lalu
/// halaman kartu memuat angka finalnya dari server. Dengan begitu kartu tidak
/// bergantung pada state BLoC yang bisa belum memuat sesi penutup.
@injectable
class GetScheduleShareSummaryUseCase
    extends UseCase<KhatamScheduleShareSummary, GetScheduleShareSummaryParams> {
  const GetScheduleShareSummaryUseCase(
    this._personalRepository,
    this._groupRepository,
  );

  final KhatamRepository _personalRepository;
  final KhatamGroupRepository _groupRepository;

  @override
  Future<KhatamScheduleShareSummary> processCall(
    GetScheduleShareSummaryParams params,
  ) async {
    final scheduleId = params.scheduleId;
    if (scheduleId != null) {
      return _personalRepository.getScheduleShareSummary(scheduleId);
    }

    final groupId = params.groupId;
    final slotId = params.slotId;
    if (groupId == null || slotId == null) {
      throw ArgumentError(
        'Ringkasan bagikan butuh scheduleId atau groupId+slotId',
      );
    }
    return _groupRepository.getRelaySlotShareSummary(groupId, slotId);
  }
}
