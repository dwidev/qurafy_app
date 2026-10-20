import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

class FinishTargetButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const FinishTargetButton({super.key, this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      decoration: BoxDecoration(
        color: isDark ? colors.surface : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circular Check Icon Badge
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? colors.edgeSoft : const Color(0xFFE5E5E5),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(LucideIcons.check, size: 24, color: colors.ink),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Heading Title
          Text(
            'Sudah selesai membaca hari ini?',
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space2),

          // Description
          Text(
            'Tandai target ayat ini selesai untuk memperbarui progres '
            'Khatam Planner-mu.',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Tombol aksi pakai basis gelap elegant (QfButton.dark) — gradasi
          // sama dengan tombol gelap lain di app, bukan hitam pekat rata.
          QfButton(
            onPressed: isLoading ? null : onPressed,
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            pill: true,
            expand: true,
            label: isLoading ? null : 'Tandai selesai',
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
