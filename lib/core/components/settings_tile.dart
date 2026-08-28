import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';

class SettingsTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SettingsTile({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space2,
        ),
        title: Text(
          title,
          style: typography.body.copyWith(fontWeight: FontWeight.w500, color: colors.ink),
        ),
        subtitle: subtitle != null
            ? Text(subtitle!, style: typography.caption.copyWith(color: colors.muted))
            : null,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}

class ThemeSwatch extends StatelessWidget {
  final Color paperColor;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  const ThemeSwatch({
    super.key,
    required this.paperColor,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: paperColor,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? colors.accent : colors.edge,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
