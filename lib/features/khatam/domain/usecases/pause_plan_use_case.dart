import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/pause_result.dart';
import '../repositories/khatam_repository.dart';

/// Batas `reasonNote` (`docs/api-contract.md` §3.13).
const int maxPauseReasonNoteLength = 280;

@injectable
class PausePlanUseCase extends UseCase<PauseResult, PausePlanParams> {
  final KhatamRepository _repository;

  const PausePlanUseCase(this._repository);

  @override
  Future<PauseResult> processCall(PausePlanParams params) {
    if (params.planId.trim().isEmpty) {
      throw const ServerException(
        message: 'Rencana khatam tidak ditemukan.',
        code: 'KHATAM_PLAN_NOT_FOUND',
      );
    }

    // Tanggal yang sudah lewat ditolak server sebagai INVALID_REQUEST; menahan
    // di sini hanya menghemat satu perjalanan, bukan menggantikan validasinya.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endDate = DateTime(
      params.endDate.year,
      params.endDate.month,
      params.endDate.day,
    );
    if (endDate.isBefore(today)) {
      throw const ServerException(
        message: 'Tanggal selesai jeda tidak boleh sebelum hari ini.',
        code: 'KHATAM_PAUSE_END_DATE_PAST',
      );
    }

    // Dua aturan alasan di §3.13: catatan hanya sah bersama pilihan, dan
    // panjangnya dibatasi 280 karakter.
    final note = params.reasonNote?.trim() ?? '';
    if (note.isNotEmpty && params.reason == null) {
      throw const ServerException(
        message: 'Pilih alasan menjeda sebelum menulis catatan.',
        code: 'KHATAM_PAUSE_REASON_REQUIRED',
      );
    }
    if (note.length > maxPauseReasonNoteLength) {
      throw const ServerException(
        message: 'Catatan alasan maksimal $maxPauseReasonNoteLength karakter.',
        code: 'KHATAM_PAUSE_NOTE_TOO_LONG',
      );
    }

    return _repository.pausePlan(params);
  }
}
