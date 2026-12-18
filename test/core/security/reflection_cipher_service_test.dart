import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/security/reflection_cipher_service.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

void main() {
  late MockSecureStorageService mockSecureStorage;
  late ReflectionCipherServiceImpl service;
  final memoryStorage = <String, String>{};

  setUp(() {
    mockSecureStorage = MockSecureStorageService();
    memoryStorage.clear();

    when(() => mockSecureStorage.read(any())).thenAnswer((invocation) async {
      final key = invocation.positionalArguments[0] as String;
      return memoryStorage[key];
    });

    when(() => mockSecureStorage.write(any(), any()))
        .thenAnswer((invocation) async {
          final key = invocation.positionalArguments[0] as String;
          final val = invocation.positionalArguments[1] as String;
          memoryStorage[key] = val;
        });

    when(() => mockSecureStorage.delete(any())).thenAnswer((invocation) async {
      final key = invocation.positionalArguments[0] as String;
      memoryStorage.remove(key);
    });

    service = ReflectionCipherServiceImpl(mockSecureStorage);
  });

  group('ReflectionCipherService (E2E Encrypted - Opsi 1)', () {
    const testUserId = 'user-123-uuid';
    const testNote =
        'Alhamdulillah hari ini tilawah terasa sangat menenangkan hati.';

    test('generates and stores 32-byte master key if not exists', () async {
      final keyBytes = await service.getOrCreateMasterKey(testUserId);

      expect(keyBytes.length, 32);
      expect(
        memoryStorage.containsKey('reflection_master_key_$testUserId'),
        isTrue,
      );

      final secondKeyBytes = await service.getOrCreateMasterKey(testUserId);
      expect(secondKeyBytes, equals(keyBytes));
    });

    test('encrypts and decrypts text correctly (round-trip)', () async {
      final encrypted = await service.encrypt(
        plainText: testNote,
        userId: testUserId,
      );

      expect(encrypted.encryptedContent, isNotEmpty);
      expect(encrypted.encryptionIv, isNotEmpty);
      expect(encrypted.encryptedContent, isNot(equals(testNote)));

      final decrypted = await service.decrypt(
        encryptedContent: encrypted.encryptedContent,
        encryptionIv: encrypted.encryptionIv,
        userId: testUserId,
      );

      expect(decrypted, equals(testNote));
    });

    test('different encryptions of same text produce different IVs and ciphertexts', () async {
      final encrypted1 = await service.encrypt(
        plainText: testNote,
        userId: testUserId,
      );
      final encrypted2 = await service.encrypt(
        plainText: testNote,
        userId: testUserId,
      );

      expect(encrypted1.encryptionIv, isNot(equals(encrypted2.encryptionIv)));
      expect(
        encrypted1.encryptedContent,
        isNot(equals(encrypted2.encryptedContent)),
      );

      final decrypted1 = await service.decrypt(
        encryptedContent: encrypted1.encryptedContent,
        encryptionIv: encrypted1.encryptionIv,
        userId: testUserId,
      );
      final decrypted2 = await service.decrypt(
        encryptedContent: encrypted2.encryptedContent,
        encryptionIv: encrypted2.encryptionIv,
        userId: testUserId,
      );

      expect(decrypted1, equals(testNote));
      expect(decrypted2, equals(testNote));
    });

    test('decryption fails with wrong key / different user', () async {
      final encrypted = await service.encrypt(
        plainText: testNote,
        userId: testUserId,
      );

      expect(
        () async => service.decrypt(
          encryptedContent: encrypted.encryptedContent,
          encryptionIv: encrypted.encryptionIv,
          userId: 'other-user-uuid',
        ),
        throwsA(anything),
      );
    });

    test('deleteMasterKey only removes the deleted user key', () async {
      await service.getOrCreateMasterKey('user-a');
      await service.getOrCreateMasterKey('user-b');

      await service.deleteMasterKey('user-a');

      expect(
        memoryStorage.containsKey('reflection_master_key_user-a'),
        isFalse,
      );
      expect(memoryStorage.containsKey('reflection_master_key_user-b'), isTrue);
    });
  });
}
