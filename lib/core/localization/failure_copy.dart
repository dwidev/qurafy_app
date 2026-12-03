import 'package:flutter/widgets.dart';

import '../extensions/context_extension.dart';

/// Memilih teks kegagalan yang tampil ke pengguna dari [code] yang stabil.
///
/// Pesan dari API sudah terlokalisasi lewat `Accept-Language`, jadi pesan itu
/// dipertahankan. Hanya kegagalan sisi klien yang punya kode umum di sini yang
/// dipetakan ke ARB; pesan kosong jatuh ke `errorGeneric`.
String localizedFailureMessage(
  BuildContext context, {
  String? code,
  String? message,
}) {
  final l10n = context.l10n;
  final mapped = switch (code) {
    'NETWORK_ERROR' => l10n.errorNetwork,
    'CACHE_ERROR' => l10n.errorStorage,
    'UNEXPECTED_ERROR' || 'VALIDATION_ERROR' => l10n.errorGeneric,
    _ => null,
  };
  if (mapped != null) return mapped;

  final trimmed = message?.trim() ?? '';
  return trimmed.isEmpty ? l10n.errorGeneric : message!;
}
