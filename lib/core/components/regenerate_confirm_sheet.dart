import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'button.dart';

class RegenerateConfirmSheet extends StatelessWidget {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final String title;
  final String description;

  const RegenerateConfirmSheet({
    super.key,
    required this.onConfirm,
    required this.onCancel,
    this.title = 'Ubah Rencana Khatam',
    this.description = 'Jadwal harian Anda akan disesuaikan kembali. Riwayat bacaan yang sudah selesai tidak akan hilang.',
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Container(
      padding: const EdgeInsets.only(
        left: QurafySpacing.space4,
        right: QurafySpacing.space4,
        top: QurafySpacing.space4,
        bottom: QurafySpacing.space6,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(QurafySpacing.radiusXl), // radius-lg (12) is radiusXl in our spacing
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08), // shadow soft opacity <= 0.08 per section 5 & 7.5
            blurRadius: 16.0,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.edge,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(title, style: typography.heading.copyWith(color: colors.ink)),
          const SizedBox(height: QurafySpacing.space2),
          Text(description, style: typography.body.copyWith(color: colors.body)),
          const SizedBox(height: QurafySpacing.space6),
          Row(
            children: [
              Expanded(
                child: QurafyButton(
                  onPressed: onCancel,
                  variant: QurafyButtonVariant.secondary,
                  size: QurafyButtonSize.md,
                  label: 'Batal',
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: QurafyButton(
                  onPressed: onConfirm,
                  variant: QurafyButtonVariant.primary,
                  size: QurafyButtonSize.md,
                  label: 'Konfirmasi',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
