import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

import '../../domain/entities/haid_pause.dart';

/// Popup penyesuaian rencana khatam setelah haid selesai.
///
/// Pengguna wajib memilih salah satu: tetap target awal atau mundurkan target.
/// Menutup dialog tanpa memilih berarti haid tidak ditandai selesai.
class HaidEndAdjustmentDialog extends StatelessWidget {
  final int shiftDays;

  const HaidEndAdjustmentDialog({super.key, required this.shiftDays});

  static Future<HaidPlanAdjustment?> show(
    BuildContext context, {
    required int shiftDays,
  }) {
    return showDialog<HaidPlanAdjustment>(
      context: context,
      barrierDismissible: false,
      builder: (_) => HaidEndAdjustmentDialog(shiftDays: shiftDays),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final days = shiftDays < 1 ? 1 : shiftDays;

    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        l10n.haidEndAdjustmentTitle,
        style: typography.heading.copyWith(
          color: colors.ink,
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.haidEndAdjustmentBody,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
                height: 1.45,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            QfButton(
              key: const ValueKey('haid_end_keep'),
              label: l10n.haidEndAdjustmentKeepTitle,
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.md,
              expand: true,
              onPressed: () =>
                  Navigator.of(context).pop(HaidPlanAdjustment.keep),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.haidEndAdjustmentKeepBody,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.4,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            QfButton(
              key: const ValueKey('haid_end_shift'),
              label: l10n.haidEndAdjustmentShiftTitle,
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.md,
              expand: true,
              onPressed: () =>
                  Navigator.of(context).pop(HaidPlanAdjustment.shift),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.haidEndAdjustmentShiftBody(days),
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('haid_end_cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            l10n.commonCancel,
            style: typography.label.copyWith(
              color: colors.muted,
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
