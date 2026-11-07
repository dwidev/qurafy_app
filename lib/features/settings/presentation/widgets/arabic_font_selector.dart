import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';

/// Daftar pilihan khat Arab — baris datar di dalam [QfFormCard].
///
/// [disabledFontKeys] menonaktifkan pilihan tertentu tanpa menghilangkannya.
/// Dipakai mode tajwid: teks `textUthmaniTajweed` ber-script Uthmani, sehingga
/// IndoPak Nastaleeq tidak boleh dipilih.
class ArabicFontSelector extends StatelessWidget {
  final String currentFontKey;
  final ValueChanged<String> onFontSelected;
  final Set<String> disabledFontKeys;

  const ArabicFontSelector({
    super.key,
    required this.currentFontKey,
    required this.onFontSelected,
    this.disabledFontKeys = const {},
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final fonts = ReaderPreferencesConstants.availableFonts;

    return Column(
      children: fonts.asMap().entries.map((entry) {
        final index = entry.key;
        final font = entry.value;
        final key = font['key']!;
        final isSelected = key == currentFontKey;
        final isDisabled = disabledFontKeys.contains(key);
        final isLast = index == fonts.length - 1;

        return Column(
          children: [
            Opacity(
              opacity: isDisabled ? 0.4 : 1.0,
              child: InkWell(
                onTap: isDisabled ? null : () => onFontSelected(key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              font['title']!,
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.w500,
                                color: colors.ink,
                                fontSize: 14.0,
                              ),
                            ),
                            const SizedBox(height: 2.0),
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
                      const SizedBox(width: 12.0),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          'بِسْمِ اللَّهِ',
                          style: QurafyTypography.getArabicTextStyle(
                            fontFamilyKey: key,
                            fontSize: 18.0,
                            color: colors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Icon(
                        isSelected
                            ? LucideIcons.circleCheck
                            : LucideIcons.circle,
                        size: 18.0,
                        color: isSelected ? colors.accent : colors.edge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!isLast)
              Divider(
                height: 1.0,
                color: colors.edgeSoft.withValues(alpha: 0.85),
              ),
          ],
        );
      }).toList(),
    );
  }
}
