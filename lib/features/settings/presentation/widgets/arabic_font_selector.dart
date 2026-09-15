import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';

class ArabicFontSelector extends StatelessWidget {
  final String currentFontKey;
  final ValueChanged<String> onFontSelected;

  const ArabicFontSelector({
    super.key,
    required this.currentFontKey,
    required this.onFontSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final fonts = ReaderPreferencesConstants.availableFonts;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        children: fonts.asMap().entries.map((entry) {
          final index = entry.key;
          final font = entry.value;
          final isSelected = font['key'] == currentFontKey;
          final isLast = index == fonts.length - 1;

          return Column(
            children: [
              InkWell(
                onTap: () => onFontSelected(font['key']!),
                borderRadius: BorderRadius.vertical(
                  top: index == 0 ? const Radius.circular(16) : Radius.zero,
                  bottom: isLast ? const Radius.circular(16) : Radius.zero,
                ),
                child: Container(
                  color: isSelected
                      ? colors.accentSoft.withValues(alpha: 0.08)
                      : Colors.transparent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              font['title']!,
                              style: typography.body.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: isSelected ? colors.accent : colors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              font['subtitle']!,
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 12.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          'بِسْمِ اللَّهِ',
                          style: QurafyTypography.getArabicTextStyle(
                            fontFamilyKey: font['key']!,
                            fontSize: 18.0,
                            color: isSelected ? colors.accent : colors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (isSelected)
                        Icon(
                          LucideIcons.circleCheck,
                          size: 20,
                          color: colors.accent,
                        )
                      else
                        Icon(LucideIcons.circle, size: 20, color: colors.edge),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Divider(
                  color: colors.edgeSoft,
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
