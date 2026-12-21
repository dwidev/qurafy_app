import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Baris check-in ibadah Ramadan (Tilawah, Puasa, Tarawih) bergaya datar
/// dengan hairline tipis, kontras AA, dan aman untuk layar 320dp + textScale 1.3.
class RamadanCheckInTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool checked;
  final VoidCallback? onTap;
  final Key? toggleKey;

  const RamadanCheckInTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.checked,
    this.onTap,
    this.toggleKey,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final neutralBorder = isDark ? colors.edge : colors.edgeSoft;

    return QfSurfaceCard(
      key: toggleKey,
      onTap: onTap,
      radius: 16.0,
      color: checked ? colors.accentFaint : colors.surface,
      border: Border.all(
        color: checked ? colors.accent.withValues(alpha: 0.45) : neutralBorder,
        width: 1.0,
      ),
      shadow: const [],
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: QurafySpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36.0,
            height: 36.0,
            decoration: BoxDecoration(
              color: checked ? colors.accentSoft : colors.paper,
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(
                color: checked ? Colors.transparent : neutralBorder,
                width: 1.0,
              ),
            ),
            child: Icon(
              icon,
              size: 17.0,
              color: checked ? colors.accent : colors.muted,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: typography.body.copyWith(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    height: 1.3,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle!,
                    style: typography.caption.copyWith(
                      fontSize: 12.0,
                      color: colors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Semantics(
            checked: checked,
            label:
                '$title ${checked ? l10n.ramadanCheckDone : l10n.ramadanCheckPending}',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 26.0,
              height: 26.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked ? colors.accent : colors.surface,
                border: Border.all(
                  color: checked ? colors.accent : colors.edge,
                  width: 1.4,
                ),
              ),
              child: checked
                  ? Icon(LucideIcons.check, size: 14.0, color: colors.onAccent)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
