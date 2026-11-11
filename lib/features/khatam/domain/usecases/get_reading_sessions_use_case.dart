import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../khatam_group/domain/repositories/khatam_group_repository.dart';
import '../entities/reading_session.dart';
import '../repositories/khatam_repository.dart';

/// Sasaran riwayat sesi: jadwal Khatam personal atau porsi Khatam Bareng.
///
/// Endpoint kedua fitur berbeda, tetapi bentuk hasilnya sama
/// ([ReadingSession]) — jadi sheet riwayat cukup memakai satu usecase.
class GetReadingSessionsParams extends Equatable {
  final String? scheduleId;
  final String? groupId;
  final String? slotId;

  const GetReadingSessionsParams.personal({required this.scheduleId})
    : groupId = null,
      slotId = null;

  const GetReadingSessionsParams.group({
    required this.groupId,
    required this.slotId,
  }) : scheduleId = null;

  @override
  List<Object?> get props => [scheduleId, groupId, slotId];
}

/// Riwayat sesi baca untuk Khatam personal maupun Khatam Bareng.
///
/// Perbedaan endpoint berhenti di sini: pemanggil (sheet) hanya mengirim
/// [GetReadingSessionsParams], lalu menerima daftar [ReadingSession] yang
/// bentuknya sama untuk kedua fitur.
@injectable
class GetReadingSessionsUseCase
    extends UseCase<List<ReadingSession>, GetReadingSessionsParams> {
  final KhatamRepository _personalRepository;
  final KhatamGroupRepository _groupRepository;

  const GetReadingSessionsUseCase(
    this._personalRepository,
    this._groupRepository,
  );

  @override
  Future<List<ReadingSession>> processCall(GetReadingSessionsParams params) {
    final scheduleId = params.scheduleId;
    if (scheduleId != null) {
      return _personalRepository.getScheduleSessions(scheduleId);
    }

    final groupId = params.groupId;
    final slotId = params.slotId;
    if (groupId == null || slotId == null) return Future.value(const []);
    return _groupRepository.getGroupReadingSessions(groupId, slotId);
  }
}
