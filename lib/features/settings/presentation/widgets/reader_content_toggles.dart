import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Pilihan konten ayat — baris datar di dalam kartu form.
class ReaderContentToggles extends StatelessWidget {
  final bool showTranslation;
  final bool showTransliteration;
  final ValueChanged<bool> onTranslationChanged;
  final ValueChanged<bool> onTransliterationChanged;

  const ReaderContentToggles({
    super.key,
    required this.showTranslation,
    required this.showTransliteration,
    required this.onTranslationChanged,
    required this.onTransliterationChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        ReaderToggleItem(
          icon: LucideIcons.languages,
          title: context.l10n.settingsTranslationTitle,
          subtitle: context.l10n.settingsTranslationSubtitle,
          value: showTranslation,
          onChanged: onTranslationChanged,
        ),
        Divider(height: 1.0, color: colors.edgeSoft.withValues(alpha: 0.85)),
        ReaderToggleItem(
          icon: LucideIcons.type,
          title: context.l10n.settingsTransliterationTitle,
          subtitle: context.l10n.settingsTransliterationSubtitle,
          value: showTransliteration,
          onChanged: onTransliterationChanged,
        ),
      ],
    );
  }
}

class ReaderToggleItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Ikon info opsional di sisi kanan judul. Null = ikon tidak ditampilkan.
  final VoidCallback? onInfoPressed;

  const ReaderToggleItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.onInfoPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          Icon(icon, size: 20.0, color: colors.muted),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.ink,
                    fontSize: 14.0,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          if (onInfoPressed != null)
            IconButton(
              icon: Icon(LucideIcons.info, size: 18.0, color: colors.accent),
              onPressed: onInfoPressed,
              tooltip: context.l10n.settingsTajweedGuideTooltip,
              visualDensity: VisualDensity.compact,
            ),
          Switch.adaptive(
            value: value,
            activeTrackColor: colors.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
