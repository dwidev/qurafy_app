import 'dart:math';

final _random = Random.secure();

/// Membuat UUID v4 untuk field `requestId` (kunci idempotensi request tulis).
///
/// Dipakai ulang oleh endpoint mana pun yang menerima `requestId` di body,
/// seperti `POST /api/v1/habits` (`docs/api-contract.md` §12.2).
String generateRequestId() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-'
      '${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}
