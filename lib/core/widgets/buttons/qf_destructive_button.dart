import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QfDestructiveButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double height;

  const QfDestructiveButton({
    super.key,
    required this.label,
    this.icon = LucideIcons.trash2,
    this.onPressed,
    this.isLoading = false,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    const destructiveColor = Color(0xFFEF4444);
    final destructiveBg = isDark
        ? const Color(0xFF241414)
        : const Color(0xFFFEF2F2);
    final destructiveBorder = isDark
        ? const Color(0xFF3F1D1D)
        : const Color(0xFFFEE2E2);

    final isEnabled = onPressed != null && !isLoading;

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: isEnabled ? destructiveBg : destructiveBg.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isEnabled
              ? destructiveBorder
              : destructiveBorder.withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onPressed : null,
          borderRadius: BorderRadius.circular(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(destructiveColor),
                  ),
                )
              else if (icon != null) ...[
                Icon(icon, size: 18, color: destructiveColor),
                const SizedBox(width: 8),
              ],
              // Label boleh panjang: `Flexible` + ellipsis menjaga tombol tetap
              // di dalam lebar sempit, bukan meluber ke kanan.
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isEnabled
                        ? destructiveColor
                        : destructiveColor.withValues(alpha: 0.5),
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
