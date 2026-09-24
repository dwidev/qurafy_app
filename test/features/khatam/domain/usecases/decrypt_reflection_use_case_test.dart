import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/security/reflection_cipher_service.dart';
import 'package:qurafy_app/features/khatam/domain/entities/schedule_reflection.dart';
import 'package:qurafy_app/features/khatam/domain/usecases/decrypt_reflection_use_case.dart';

class MockReflectionCipherService extends Mock
    implements ReflectionCipherService {}

void main() {
  late MockReflectionCipherService mockCipherService;
  late DecryptReflectionUseCase useCase;

  setUp(() {
    mockCipherService = MockReflectionCipherService();
    useCase = DecryptReflectionUseCase(mockCipherService);
  });

  const tUserId = 'user-123';
  const tReflection = ScheduleReflection(
    feelingEmoji: '🤲',
    feelingLabel: 'Syukur',
    encryptedContent: 'enc-content',
    encryptionIv: 'enc-iv',
  );

  test('calls cipherService.decrypt and returns decrypted string', () async {
    when(
      () => mockCipherService.decrypt(
        encryptedContent: 'enc-content',
        encryptionIv: 'enc-iv',
        userId: tUserId,
      ),
    ).thenAnswer((_) async => 'Catatan tersimpan');

    final result = await useCase(
      const DecryptReflectionParams(reflection: tReflection, userId: tUserId),
    );

    expect(result.isRight(), isTrue);
    result.fold(
      (_) => fail('Should succeed'),
      (text) => expect(text, 'Catatan tersimpan'),
    );
  });

  test(
    'returns empty string when reflection has no encrypted content',
    () async {
      const emptyReflection = ScheduleReflection(
        feelingEmoji: '🤲',
        feelingLabel: 'Syukur',
      );

      final result = await useCase(
        const DecryptReflectionParams(
          reflection: emptyReflection,
          userId: tUserId,
        ),
      );

      expect(result.isRight(), isTrue);
      result.fold((_) => fail('Should succeed'), (text) => expect(text, ''));
      verifyNever(
        () => mockCipherService.decrypt(
          encryptedContent: any(named: 'encryptedContent'),
          encryptionIv: any(named: 'encryptionIv'),
          userId: any(named: 'userId'),
        ),
      );
    },
  );
}
