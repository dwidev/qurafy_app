import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../storage/secure_storage_service.dart';

class EncryptedReflectionPayload extends Equatable {
  final String encryptedContent;
  final String encryptionIv;

  const EncryptedReflectionPayload({
    required this.encryptedContent,
    required this.encryptionIv,
  });

  @override
  List<Object?> get props => [encryptedContent, encryptionIv];
}

abstract class ReflectionCipherService {
  Future<List<int>> getOrCreateMasterKey(String userId);

  Future<EncryptedReflectionPayload> encrypt({
    required String plainText,
    required String userId,
  });

  Future<String> decrypt({
    required String encryptedContent,
    required String encryptionIv,
    required String userId,
  });

  /// Hapus master key milik [userId] — hanya untuk alur hapus akun, bukan
  /// logout biasa (refleksi terenkripsi harus tetap bisa dibuka saat login
  /// kembali di perangkat yang sama).
  Future<void> deleteMasterKey(String userId);
}

@LazySingleton(as: ReflectionCipherService)
class ReflectionCipherServiceImpl implements ReflectionCipherService {
  final SecureStorageService _secureStorageService;
  final AesGcm _algorithm;

  ReflectionCipherServiceImpl(this._secureStorageService)
    : _algorithm = AesGcm.with256bits();

  // Internal constructor for test injection
  ReflectionCipherServiceImpl.withAlgorithm(
    this._secureStorageService,
    this._algorithm,
  );

  static String _storageKey(String userId) => 'reflection_master_key_$userId';

  @override
  Future<List<int>> getOrCreateMasterKey(String userId) async {
    final key = _storageKey(userId);
    final storedKey = await _secureStorageService.read(key);

    if (storedKey != null && storedKey.isNotEmpty) {
      return base64Decode(storedKey);
    }

    final newSecretKey = await _algorithm.newSecretKey();
    final keyBytes = await newSecretKey.extractBytes();
    await _secureStorageService.write(key, base64Encode(keyBytes));
    return keyBytes;
  }

  @override
  Future<void> deleteMasterKey(String userId) =>
      _secureStorageService.delete(_storageKey(userId));

  @override
  Future<EncryptedReflectionPayload> encrypt({
    required String plainText,
    required String userId,
  }) async {
    final keyBytes = await getOrCreateMasterKey(userId);
    final secretKey = SecretKey(keyBytes);

    final clearTextBytes = utf8.encode(plainText);
    final secretBox = await _algorithm.encrypt(
      clearTextBytes,
      secretKey: secretKey,
    );

    final cipherWithMac = secretBox.concatenation(nonce: false);

    return EncryptedReflectionPayload(
      encryptedContent: base64Encode(cipherWithMac),
      encryptionIv: base64Encode(secretBox.nonce),
    );
  }

  @override
  Future<String> decrypt({
    required String encryptedContent,
    required String encryptionIv,
    required String userId,
  }) async {
    final keyBytes = await getOrCreateMasterKey(userId);
    final secretKey = SecretKey(keyBytes);

    final cipherWithMac = base64Decode(encryptedContent);
    final nonce = base64Decode(encryptionIv);

    final extractedBox = SecretBox.fromConcatenation(
      cipherWithMac,
      nonceLength: 0,
      macLength: _algorithm.macAlgorithm.macLength,
    );

    final secretBox = SecretBox(
      extractedBox.cipherText,
      nonce: nonce,
      mac: extractedBox.mac,
    );

    final decryptedBytes = await _algorithm.decrypt(
      secretBox,
      secretKey: secretKey,
    );

    return utf8.decode(decryptedBytes);
  }
}
