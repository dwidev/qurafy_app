import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../pages/reading_session_controller.dart';

/// Confirmation dialog shown when the user tries to leave the reader.
/// Presents different copy/eligibility depending on whether the session has
/// enough elapsed time / progress to be worth saving.
class SaveSessionDialog {
  const SaveSessionDialog._();

  /// Shows the dialog and returns `true` if the user chose to save & exit
  /// (or just exit, when not eligible to save), `false` otherwise
  /// (including barrier dismiss).
  static Future<bool> show(
    BuildContext context, {
    required ReadingSessionController session,
    required String currentSurahName,
  }) async {
    final colors = context.colors;
    final typography = context.typography;

    final isEligibleToSave = session.isEligibleToSave;
    final isLimitReached = session.isSessionLimitReached;
    final secondsElapsed = session.secondsElapsed;
    final currentVerse = session.currentPosition.verse ?? 1;

    final save = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.edgeSoft, width: 1),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isEligibleToSave ? colors.accentSoft : colors.edgeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isLimitReached
                    ? LucideIcons.alertTriangle
                    : isEligibleToSave
                    ? LucideIcons.bookmarkCheck
                    : LucideIcons.logOut,
                size: 18,
                color: isLimitReached
                    ? colors.ink
                    : isEligibleToSave
                    ? colors.accent
                    : colors.muted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isLimitReached
                    ? 'Batas Sesi Tercapai'
                    : isEligibleToSave
                    ? 'Simpan Sesi Membaca?'
                    : 'Keluar Tanpa Menyimpan?',
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 17.0,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isLimitReached
                  ? 'Anda telah mencapai batas maksimal 30 sesi untuk jadwal ini. Sesi tidak dapat disimpan lagi, silakan selesaikan target jadwal bacaan Anda.'
                  : isEligibleToSave
                  ? 'Progres ayat dan waktu baca akan disimpan ke riwayat sesi target khatam Anda.'
                  : 'Posisi bacaan masih berada di ayat yang sama. Riwayat sesi tidak akan disimpan.',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                height: 1.4,
              ),
            ),
            if (isEligibleToSave) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.edgeSoft, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WAKTU BACA',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            secondsElapsed > 0
                                ? session.formattedTimer
                                : '< 15 dtk',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 14.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 28, color: colors.edgeSoft),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AYAT TERAKHIR',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$currentSurahName : $currentVerse',
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                                fontSize: 13.0,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.muted,
                    side: BorderSide(color: colors.edge, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text(
                    'Lanjut Baca',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (isEligibleToSave && !isLimitReached)
                        ? colors.ink
                        : colors.surface,
                    foregroundColor: (isEligibleToSave && !isLimitReached)
                        ? colors.paper
                        : colors.ink,
                    side: (isEligibleToSave && !isLimitReached)
                        ? null
                        : BorderSide(color: colors.edgeSoft),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: Text(
                    (isEligibleToSave && !isLimitReached)
                        ? 'Simpan & Keluar'
                        : 'Keluar',
                    style: const TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return save ?? false;
  }
}
