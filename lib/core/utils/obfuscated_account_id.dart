import 'dart:convert';

import 'package:crypto/crypto.dart';

/// ID akun ter-obfuscate untuk Play Billing (`setObfuscatedAccountId`).
///
/// Play memakai nilai ini untuk mengikat pembelian ke akun aplikasi tanpa
/// menerima identitas asli. Hash SHA-256 dipotong 32 karakter (batas Play 64).
/// Deterministik supaya pembelian lama bisa dicocokkan saat restore.
String obfuscatedAccountIdFor(String userId) {
  final digest = sha256.convert(utf8.encode(userId)).toString();
  return digest.substring(0, 32);
}
