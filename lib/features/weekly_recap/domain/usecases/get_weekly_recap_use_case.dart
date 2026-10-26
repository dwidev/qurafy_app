import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/security/reflection_cipher_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../entities/weekly_recap.dart';
import '../repositories/weekly_recap_repository.dart';

class GetWeeklyRecapParams extends Equatable {
  final String weekStart;

  const GetWeeklyRecapParams({required this.weekStart});

  @override
  List<Object?> get props => [weekStart];
}

@injectable
class GetWeeklyRecapUseCase extends UseCase<WeeklyRecap, GetWeeklyRecapParams> {
  final WeeklyRecapRepository _repository;
  final ReflectionCipherService _cipherService;
  final GetCurrentUserUseCase _getCurrentUser;

  const GetWeeklyRecapUseCase(
    this._repository,
    this._cipherService,
    this._getCurrentUser,
  );

  @override
  Future<WeeklyRecap> processCall(GetWeeklyRecapParams params) async {
    final recap = await _repository.getWeeklyRecap(weekStart: params.weekStart);

    return _decryptReflections(recap);
  }

  /// Backend hanya menyimpan mood plaintext (`feelingEmoji`/`feelingLabel`)
  /// dan body refleksi sebagai ciphertext E2E — lihat `docs/api-contract.md`
  /// §8.3. Dekripsi tanggung jawab klien, jadi dilakukan di sini (layer
  /// use case) agar UI tinggal menampilkan [WeeklyDayReflection.note].
  Future<WeeklyRecap> _decryptReflections(WeeklyRecap recap) async {
    final hasEncryptedReflection = recap.dailyBreakdown.any(
      (day) => day.schedules.any((s) => _hasEncryptedBody(s.reflection)),
    );
    if (!hasEncryptedReflection) return recap;

    final userResult = await _getCurrentUser(const NoParams());
    final userId = userResult.fold((_) => null, (user) => user?.id);

    final enriched = await Future.wait(
      recap.dailyBreakdown.map((day) => _decryptDay(day, userId)),
    );

    return recap.copyWith(dailyBreakdown: enriched);
  }

  Future<WeeklyDayBreakdown> _decryptDay(
    WeeklyDayBreakdown day,
    String? userId,
  ) async {
    // Refleksi hanya ada pada entri jadwal personal (contract §8.3).
    final personal = day.personalSchedule;
    final reflection = personal?.reflection;
    final encryptedContent = reflection?.encryptedContent;
    final encryptionIv = reflection?.encryptionIv;
    final canDecrypt =
        reflection != null &&
        encryptedContent != null &&
        encryptedContent.isNotEmpty &&
        encryptionIv != null &&
        encryptionIv.isNotEmpty;
    if (userId == null || !canDecrypt) return day;

    String? note;
    try {
      note = await _cipherService.decrypt(
        encryptedContent: encryptedContent,
        encryptionIv: encryptionIv,
        userId: userId,
      );
    } catch (_) {
      // Gagal dekripsi (key hilang/rusak) → biarkan note kosong, jangan
      // gagalkan seluruh rekap.
      note = null;
    }

    return day.copyWith(
      schedules: [
        for (final schedule in day.schedules)
          identical(schedule, personal)
              ? schedule.copyWith(reflection: reflection.copyWith(note: note))
              : schedule,
      ],
    );
  }

  bool _hasEncryptedBody(WeeklyDayReflection? reflection) {
    final content = reflection?.encryptedContent;
    final iv = reflection?.encryptionIv;
    return content != null && content.isNotEmpty && iv != null && iv.isNotEmpty;
  }
}
