import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design_system/spacing.dart';
import '../../extensions/context_extension.dart';
import '../buttons/qf_button.dart';

/// Overlay setelah **jadwal hari ini** tuntas (bukan khatam penuh).
///
/// Sheet ini sengaja hanya tahu angka dan dua aksi; pemanggil yang memutuskan
/// apa arti "bagikan" (membuka kartu) dan apa arti "nanti saja" (menutup
/// pembaca). Dengan begitu widget ini tidak terikat fitur mana pun.
class ScheduleCompletedSheet extends StatelessWidget {
  final int dayNumber;
  final int totalDays;
  final int percentCompleted;
  final int streakDays;

  /// Dipanggil setelah sheet tertutup dan pengguna memilih berbagi.
  final VoidCallback onShare;

  /// Dipanggil setelah sheet tertutup tanpa berbagi.
  final VoidCallback onDismiss;

  const ScheduleCompletedSheet({
    super.key,
    required this.dayNumber,
    required this.totalDays,
    required this.percentCompleted,
    required this.streakDays,
    required this.onShare,
    required this.onDismiss,
  });

  static Future<void> show(
    BuildContext context, {
    required int dayNumber,
    required int totalDays,
    required int percentCompleted,
    required int streakDays,
    required VoidCallback onShare,
    required VoidCallback onDismiss,
  }) {
    final colors = context.colors;
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ScheduleCompletedSheet(
        dayNumber: dayNumber,
        totalDays: totalDays,
        percentCompleted: percentCompleted,
        streakDays: streakDays,
        onShare: onShare,
        onDismiss: onDismiss,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space3,
          QurafySpacing.space5,
          QurafySpacing.space5,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            Row(
              children: [
                Container(
                  width: 32.0,
                  height: 32.0,
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.checkCheck,
                    size: 16.0,
                    color: colors.accentDeep,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Text(
                    'Jadwal hari $dayNumber selesai',
                    style: typography.heading.copyWith(
                      fontSize: 16.0,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              '$percentCompleted% perjalanan khatammu tuntas · '
              '$streakDays hari beruntun. Bagikan momen ini sebagai kartu?',
              style: typography.body.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: colors.muted,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(
              onPressed: () {
                Navigator.pop(context);
                onShare();
              },
              variant: QfButtonVariant.primary,
              size: QfButtonSize.lg,
              icon: LucideIcons.share2,
              label: 'Bagikan kartu',
              expand: true,
            ),
            const SizedBox(height: QurafySpacing.space2),
            QfButton(
              onPressed: () {
                Navigator.pop(context);
                onDismiss();
              },
              size: QfButtonSize.lg,
              label: 'Nanti saja',
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}
