import 'package:injectable/injectable.dart';

import '../../../../core/security/reflection_cipher_service.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/schedule_reflection.dart';

class DecryptReflectionParams {
  final ScheduleReflection reflection;
  final String userId;

  const DecryptReflectionParams({
    required this.reflection,
    required this.userId,
  });
}

@injectable
class DecryptReflectionUseCase
    extends UseCase<String, DecryptReflectionParams> {
  final ReflectionCipherService _cipherService;

  const DecryptReflectionUseCase(this._cipherService);

  @override
  Future<String> processCall(DecryptReflectionParams params) async {
    final encryptedContent = params.reflection.encryptedContent;
    final encryptionIv = params.reflection.encryptionIv;

    if (encryptedContent == null ||
        encryptedContent.isEmpty ||
        encryptionIv == null ||
        encryptionIv.isEmpty) {
      return '';
    }

    return _cipherService.decrypt(
      encryptedContent: encryptedContent,
      encryptionIv: encryptionIv,
      userId: params.userId,
    );
  }
}
