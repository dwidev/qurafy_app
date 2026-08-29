import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class RegenerateConfirmSheet extends StatelessWidget {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const RegenerateConfirmSheet({
    super.key,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: colors.edge,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          Text(
            'Ubah Target Selesai',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Dengan mengubah target selesai, sisa jadwal harianmu akan disusun ulang. Riwayat bacaan yang sudah selesai tidak akan hilang.',
            style: typography.body.copyWith(color: colors.muted),
          ),
          const SizedBox(height: QurafySpacing.space4),

          Row(
            children: [
              Expanded(
                child: QfButton(
                  onPressed: onCancel,
                  variant: QfButtonVariant.secondary,
                  label: 'Batal',
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: QfButton(
                  onPressed: onConfirm,
                  variant: QfButtonVariant.primary,
                  label: 'Ubah Jadwal',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
