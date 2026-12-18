import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// ID akun ter-obfuscate untuk Play Billing (`setObfuscatedAccountId`).
///
/// Play memakai nilai ini untuk mengikat pembelian ke akun aplikasi tanpa
/// menerima identitas asli. Hash SHA-256 dipotong 32 karakter (batas Play 64).
/// Deterministik supaya pembelian lama bisa dicocokkan saat restore.
String obfuscatedAccountIdFor(String userId) {
  final digest = sha256.convert(utf8.encode(userId)).toString();
  return digest.substring(0, 32);
}

/// `appAccountToken` iOS dari 32 hex yang sama, diformat UUID 8-4-4-4-12.
///
/// StoreKit2 hanya menerima UUID valid; string hex tanpa hyphen diabaikan
/// sehingga `appAccountToken` transaksi menjadi nil.
String iosAppAccountTokenFor(String userId) {
  final hex = obfuscatedAccountIdFor(userId);
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}

/// Nilai `applicationUserName` sesuai platform toko: iOS memakai UUID
/// `appAccountToken`, Android tetap 32 hex untuk `obfuscatedAccountId`.
String purchaseApplicationUserNameFor(
  String userId, {
  TargetPlatform? platform,
}) {
  final resolved = platform ?? defaultTargetPlatform;
  return resolved == TargetPlatform.iOS
      ? iosAppAccountTokenFor(userId)
      : obfuscatedAccountIdFor(userId);
}
