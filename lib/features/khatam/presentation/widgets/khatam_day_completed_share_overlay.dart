import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import 'emoji_rain_animation.dart';

/// Overlay perayaan setelah jadwal hari ini tuntas.
///
/// Seluruh isi duduk langsung di atas latar gelap — tanpa kartu putih — supaya
/// terasa seperti momen, bukan formulir. Emoji hujan turun **di atas** teks dan
/// tombol, jadi perayaannya tetap terlihat saat pengguna membaca angkanya.
///
/// Overlay ini sengaja tidak tahu ke mana "bagikan" pergi: ia hanya mengembalikan
/// `true` lewat [show], dan pemanggil yang membuka kartu bagikan. Barrier tidak
/// bisa ditutup dengan tap di luar, supaya pengguna memilih "Bagikan" atau
/// "Nanti saja".
class KhatamDayCompletedShareOverlay extends StatelessWidget {
  final String? planTitle;
  final int dayNumber;
  final int totalDays;
  final int percentCompleted;
  final int streakDays;

  /// Emoji perasaan yang dipilih pengguna setelah membaca; jatuh sebagai hujan
  /// dan menjadi ikon utama overlay. Emoji kosong jatuh ke `🎉`.
  final String emoji;

  const KhatamDayCompletedShareOverlay({
    super.key,
    required this.planTitle,
    required this.dayNumber,
    required this.totalDays,
    required this.percentCompleted,
    required this.streakDays,
    required this.emoji,
  });

  /// Menampilkan overlay; `true` berarti pengguna memilih membagikan kartu.
  static Future<bool> show(
    BuildContext context, {
    required int dayNumber,
    required int totalDays,
    required int percentCompleted,
    required int streakDays,
    required String emoji,
    String? planTitle,
  }) async {
    final result = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.l10n.khatamDayCompletedSubtitle,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => KhatamDayCompletedShareOverlay(
        planTitle: planTitle,
        dayNumber: dayNumber,
        totalDays: totalDays,
        percentCompleted: percentCompleted,
        streakDays: streakDays,
        emoji: emoji,
      ),
      transitionBuilder: (_, animation, _, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8.0 * curve.value,
            sigmaY: 8.0 * curve.value,
          ),
          child: FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curve),
              child: child,
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final light = Colors.white;

    return Material(
      color: Colors.transparent,
      // Latar overlay selalu gelap, jadi tema dipaksa gelap agar token teks dan
      // tombol tidak berubah terang di mode terang.
      child: Theme(
        data: QurafyTheme.dark,
        child: Builder(
          builder: (context) {
            final colors = context.colors;
            final typography = context.typography;
            final l10n = context.l10n;

            return Stack(
              children: [
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space6,
                        vertical: QurafySpacing.space5,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 104.0,
                                height: 104.0,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: light.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: light.withValues(alpha: 0.10),
                                    width: 1.0,
                                  ),
                                ),
                                child: Text(
                                  emoji.isEmpty ? '🎉' : emoji,
                                  style: const TextStyle(fontSize: 52.0),
                                ),
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space6),
                            Text(
                              l10n.khatamDayCompletedTitle,
                              textAlign: TextAlign.center,
                              style: typography.heading.copyWith(
                                fontSize: 24.0,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                                color: colors.ink,
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space2),
                            Text(
                              planTitle == null || planTitle!.isEmpty
                                  ? l10n.khatamDayCompletedSubtitle
                                  : l10n.khatamDayCompletedSubtitleWithPlan(
                                      planTitle!,
                                    ),
                              textAlign: TextAlign.center,
                              style: typography.body.copyWith(
                                fontSize: 13.0,
                                height: 1.5,
                                color: colors.muted,
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space6),
                            Row(
                              children: [
                                Expanded(
                                  child: _Stat(
                                    value: '$dayNumber/$totalDays',
                                    label: l10n.khatamStatDays,
                                  ),
                                ),
                                _Divider(color: light.withValues(alpha: 0.12)),
                                Expanded(
                                  child: _Stat(
                                    value: '$percentCompleted%',
                                    label: l10n.khatamStatProgress,
                                  ),
                                ),
                                _Divider(color: light.withValues(alpha: 0.12)),
                                Expanded(
                                  child: _Stat(
                                    value: '$streakDays',
                                    label: l10n.khatamStatStreak,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: QurafySpacing.space8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _OverlayAction(
                                  label: l10n.khatamShareLaterCta,
                                  onTap: () => Navigator.of(context).pop(false),
                                ),
                                Container(
                                  width: 1.0,
                                  height: 20.0,
                                  color: light.withValues(alpha: 0.16),
                                ),
                                _OverlayAction(
                                  label: l10n.coreShareLabel,
                                  icon: LucideIcons.share2,
                                  onTap: () => Navigator.of(context).pop(true),
                                  emphasized: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: EmojiRainAnimation(
                    emoji: emoji.isEmpty ? '🎉' : emoji,
                    duration: const Duration(milliseconds: 4000),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Satu angka ringkas di dalam overlay capaian.
class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.body.copyWith(
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          label,
          style: typography.caption.copyWith(
            fontSize: 11.5,
            color: colors.muted,
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  final Color color;

  const _Divider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(width: 1.0, height: 28.0, color: color);
  }
}

/// Aksi teks polos di baris bawah overlay: dua pilihan berdampingan dengan
/// pemisah tipis, bukan dua tombol lebar yang saling menjauh.
class _OverlayAction extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool emphasized;

  const _OverlayAction({
    required this.label,
    required this.onTap,
    this.icon,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final color = emphasized ? colors.ink : colors.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16.0, color: color),
              const SizedBox(width: 6.0),
            ],
            Text(
              label,
              style: typography.body.copyWith(
                fontSize: 15.0,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
