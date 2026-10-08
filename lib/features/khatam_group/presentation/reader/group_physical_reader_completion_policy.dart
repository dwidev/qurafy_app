import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/reader/reader_completion_policy.dart';
import '../../../../core/reader/save_context.dart';

/// Completion policy untuk sesi fisik (mushaf) Khatam Bareng.
///
/// Berbeda dengan jadwal personal yang menampilkan [FeelAfterReadOverlay] dan
/// bisa membuka halaman khatam selesai, sesi grup hanya perlu menyimpan
/// progres giliran estafet. Setelah save berhasil, halaman langsung pop.
class GroupPhysicalReaderCompletionPolicy implements ReaderCompletionPolicy {
  const GroupPhysicalReaderCompletionPolicy();

  @override
  bool get hasCompletionFlow => false;

  @override
  Future<void> complete(
    BuildContext context,
    SaveContext saveContext,
    dynamic saveResult,
  ) async {
    // Grup tidak menampilkan feeling/reflection overlay; save-nya sudah
    // di-trigger oleh save policy. Cukup tutup layar timer.
    if (context.mounted) {
      context.pop();
    }
  }
}
