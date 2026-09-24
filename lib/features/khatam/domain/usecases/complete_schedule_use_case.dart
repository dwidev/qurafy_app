import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';
import '../../../../core/security/reflection_cipher_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/usecases/get_current_user_use_case.dart';
import '../entities/complete_schedule_result.dart';
import '../entities/reading_position.dart';
import '../entities/schedule_reflection.dart';
import '../repositories/khatam_repository.dart';

class CompleteScheduleWithReflectionParams {
  final String scheduleId;
  final ReadingPosition endPosition;
  final String endedAt; // ISO 8601
  final int durationSeconds;
  final String? requestId;
  final String? feelingEmoji;
  final String? feelingLabel;
  final String? plainReflectionText;
  final String? userId;

  const CompleteScheduleWithReflectionParams({
    required this.scheduleId,
    required this.endPosition,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.feelingEmoji,
    this.feelingLabel,
    this.plainReflectionText,
    this.userId,
  });
}

@injectable
class CompleteScheduleUseCase
    extends
        UseCase<CompleteScheduleResult, CompleteScheduleWithReflectionParams> {
  final KhatamRepository _repository;
  final ReflectionCipherService _cipherService;
  final GetCurrentUserUseCase _getCurrentUser;

  const CompleteScheduleUseCase(
    this._repository,
    this._cipherService,
    this._getCurrentUser,
  );

  @override
  Future<CompleteScheduleResult> processCall(
    CompleteScheduleWithReflectionParams params,
  ) async {
    final page = params.endPosition.page ?? 0;
    if (page < 1 || page > 604) {
      throw const ServerException(
        message: 'Halaman batas akhir tidak valid (1-604).',
      );
    }

    ScheduleReflection? reflection;

    if (params.feelingEmoji != null && params.feelingEmoji!.isNotEmpty) {
      String? encryptedContent;
      String? encryptionIv;

      final plainText = params.plainReflectionText?.trim();
      if (plainText != null && plainText.isNotEmpty) {
        String? targetUserId = params.userId;

        if (targetUserId == null || targetUserId.isEmpty) {
          final userResult = await _getCurrentUser(const NoParams());
          targetUserId = userResult.fold((_) => null, (u) => u?.id);
        }

        if (targetUserId != null && targetUserId.isNotEmpty) {
          try {
            final encryptedPayload = await _cipherService.encrypt(
              plainText: plainText,
              userId: targetUserId,
            );
            encryptedContent = encryptedPayload.encryptedContent;
            encryptionIv = encryptedPayload.encryptionIv;
          } catch (_) {
            // Fallback: kirim feeling tanpa teks enkripsi jika terjadi issue kripto
          }
        }
      }

      reflection = ScheduleReflection(
        feelingEmoji: params.feelingEmoji!,
        feelingLabel: params.feelingLabel ?? '',
        encryptedContent: encryptedContent,
        encryptionIv: encryptionIv,
      );
    }

    final repoParams = CompleteScheduleParams(
      scheduleId: params.scheduleId,
      endPosition: params.endPosition,
      endedAt: params.endedAt,
      durationSeconds: params.durationSeconds,
      requestId: params.requestId,
      reflection: reflection,
    );

    return _repository.completeSchedule(repoParams);
  }
}
