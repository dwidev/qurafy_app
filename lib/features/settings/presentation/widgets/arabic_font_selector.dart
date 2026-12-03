import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import 'reader_preferences_constants.dart';

/// Daftar pilihan khat Arab — baris datar di dalam [QfFormCard].
///
/// [disabledFontKeys] menonaktifkan pilihan tertentu tanpa menghilangkannya.
/// Dipakai mode tajwid: teks `textUthmaniTajweed` ber-script Uthmani, sehingga
/// IndoPak Nastaleeq tidak boleh dipilih.
class ArabicFontSelector extends StatefulWidget {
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
  State<ArabicFontSelector> createState() => _ArabicFontSelectorState();
}

class _ArabicFontSelectorState extends State<ArabicFontSelector> {
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();
  List<Map<String, String>> _visibleFonts = [];

  @override
  void initState() {
    super.initState();
    _updateVisibleFonts();
  }

  @override
  void didUpdateWidget(covariant ArabicFontSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.disabledFontKeys != widget.disabledFontKeys) {
      _updateVisibleFonts();
    }
  }

  void _updateVisibleFonts() {
    final fonts = ReaderPreferencesConstants.availableFonts
        .where((font) => !widget.disabledFontKeys.contains(font['key']!))
        .toList();

    // Handle removal of fonts that are no longer visible
    final removedFonts = _visibleFonts
        .where((font) => !fonts.any((f) => f['key'] == font['key']))
        .toList();

    for (final font in removedFonts) {
      final index = _visibleFonts.indexOf(font);
      if (index >= 0 && index < _visibleFonts.length) {
        _listKey.currentState?.removeItem(
          index,
          (context, animation) => _buildFontItem(
            context,
            font,
            animation,
            isLast: false,
            isSelected: font['key'] == widget.currentFontKey,
            isDisabled: false,
          ),
        );
      }
    }

    // Handle insertion of fonts that are now visible
    final insertedFonts = fonts
        .where((font) => !_visibleFonts.any((f) => f['key'] == font['key']))
        .toList();

    for (final font in insertedFonts) {
      final index = fonts.indexOf(font);
      _listKey.currentState?.insertItem(
        index,
        duration: const Duration(milliseconds: 300),
      );
    }

    _visibleFonts = fonts;
  }

  @override
  Widget build(BuildContext context) {
    // Calculate dynamic height: 70px per font item + 20px padding
    final height = (_visibleFonts.length * 70.0) + 20.0;

    return SizedBox(
      height: height,
      child: AnimatedList(
        physics: NeverScrollableScrollPhysics(),
        key: _listKey,
        initialItemCount: _visibleFonts.length,
        itemBuilder: (context, index, animation) {
          final font = _visibleFonts[index];
          final key = font['key']!;
          final isSelected = key == widget.currentFontKey;
          final isLast = index == _visibleFonts.length - 1;

          return _buildFontItem(
            context,
            font,
            animation,
            isLast: isLast,
            isSelected: isSelected,
            isDisabled: false,
          );
        },
      ),
    );
  }

  Widget _buildFontItem(
    BuildContext context,
    Map<String, String> font,
    Animation<double> animation, {
    required bool isLast,
    required bool isSelected,
    required bool isDisabled,
  }) {
    final colors = context.colors;
    final typography = context.typography;
    final key = font['key']!;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final opacity = animation.value;
        final scale = 0.95 + (0.05 * animation.value);

        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0.0 : 8.0),
              child: InkWell(
                onTap: () => widget.onFontSelected(key),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ReaderPreferencesConstants.getLocalizedFontTitle(
                                context,
                                key,
                              ),
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.w500,
                                color: colors.ink,
                                fontSize: 14.0,
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              ReaderPreferencesConstants.getLocalizedFontSubtitle(
                                context,
                                key,
                              ),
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
          ),
        );
      },
    );
  }
}
