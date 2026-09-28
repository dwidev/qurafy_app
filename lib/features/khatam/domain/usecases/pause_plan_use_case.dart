import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/pause_result.dart';
import '../repositories/khatam_repository.dart';

@injectable
class PausePlanUseCase extends UseCase<PauseResult, PausePlanParams> {
  final KhatamRepository _repository;

  const PausePlanUseCase(this._repository);

  @override
  Future<PauseResult> processCall(PausePlanParams params) {
    if (params.planId.trim().isEmpty) {
      throw const ServerException(message: 'Rencana khatam tidak ditemukan.');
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
      );
    }

    return _repository.pausePlan(params);
  }
}
