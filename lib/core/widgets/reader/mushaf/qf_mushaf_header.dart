import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';

/// Header reader mushaf.
///
/// Mode global cukup mengirim [surahName], [surahNameArabic], [pageNumber], dan
/// [juzNumber]. Mode plan (khatam) menambahkan [timerText] / [onToggleTimer]
/// untuk menampilkan timer sesi serta [targetTitle] untuk pita "TARGET JADWAL"
/// di bawah header.
class QfMushafHeader extends StatelessWidget {
  final String surahName;
  final String surahNameArabic;
  final int pageNumber;
  final int juzNumber;
  final VoidCallback onBackPressed;

  /// Timer sesi baca. Bila null, tombol timer tidak ditampilkan.
  final String? timerText;
  final bool isTimerRunning;
  final VoidCallback? onToggleTimer;

  /// Judul target jadwal. Bila null, pita "TARGET JADWAL" tidak ditampilkan.
  final String? targetTitle;

  const QfMushafHeader({
    super.key,
    required this.surahName,
    required this.surahNameArabic,
    required this.pageNumber,
    required this.juzNumber,
    required this.onBackPressed,
    this.timerText,
    this.isTimerRunning = true,
    this.onToggleTimer,
    this.targetTitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 0.8)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space3,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    LucideIcons.chevronLeft,
                    color: colors.ink,
                    size: 22,
                  ),
                  onPressed: onBackPressed,
                  tooltip: 'Kembali',
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: QurafySpacing.space1),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            surahName,
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              fontSize: 14.5,
                            ),
                          ),
                          if (surahNameArabic.isNotEmpty) ...[
                            const SizedBox(width: QurafySpacing.space2),
                            Text(
                              surahNameArabic,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: 'Scheherazade New',
                                fontFamilyFallback: const [
                                  'Noto Naskh Arabic',
                                  'serif',
                                ],
                                fontSize: 15.0,
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Juz $juzNumber  •  Halaman $pageNumber',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (timerText != null && onToggleTimer != null)
                  InkWell(
                    onTap: onToggleTimer,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 4.0,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isTimerRunning
                              ? colors.accent.withValues(alpha: 0.35)
                              : colors.edgeSoft,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isTimerRunning
                                ? LucideIcons.timer
                                : LucideIcons.pause,
                            size: 13,
                            color: isTimerRunning
                                ? colors.accent
                                : colors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timerText!,
                            style: typography.caption.copyWith(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (targetTitle != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: 6.0,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(color: colors.edgeSoft, width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.accentFaint,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'TARGET JADWAL',
                      style: typography.caption.copyWith(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: colors.accentDeep,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Expanded(
                    child: Text(
                      targetTitle!,
                      style: typography.caption.copyWith(
                        fontSize: 11.5,
                        color: colors.ink,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
