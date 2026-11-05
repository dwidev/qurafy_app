import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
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
    final isTooShort =
        !isLimitReached &&
        session.hasProgress &&
        session.secondsElapsed < ReadingSessionController.minSessionSeconds;
    final secondsElapsed = session.secondsElapsed;
    final currentVerse = session.currentPosition.verse;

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
                    : isTooShort
                    ? 'Belum Bisa Menyimpan'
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
                  : isTooShort
                  ? 'Sesi baru bisa disimpan setelah membaca minimal 1 menit. Lanjutkan bacaan sebentar lagi.'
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
                child: _SaveExitButton(
                  isPrimary: isEligibleToSave && !isLimitReached,
                  onPressed: () => Navigator.pop(dialogContext, true),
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

/// Tombol "Simpan & Keluar" / "Keluar": latar gelap bergradasi elegant saat
/// menjadi aksi utama (sesi layak disimpan), atau surface ber-border saat
/// aksi sekunder.
class _SaveExitButton extends StatelessWidget {
  final bool isPrimary;
  final VoidCallback onPressed;

  const _SaveExitButton({required this.isPrimary, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final button = ElevatedButton(
      onPressed: onPressed,
      clipBehavior: Clip.antiAlias,
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? Colors.transparent : colors.surface,
        foregroundColor: isPrimary ? colors.paper : colors.ink,
        side: isPrimary ? null : BorderSide(color: colors.edgeSoft),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      child: Text(
        isPrimary ? 'Simpan & Keluar' : 'Keluar',
        style: const TextStyle(fontSize: 13.0, fontWeight: FontWeight.bold),
      ),
    );

    if (!isPrimary) return button;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: kQfDarkGradient,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.planSurfaceBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: button,
    );
  }
}
