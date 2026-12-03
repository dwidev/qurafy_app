import 'package:flutter/widgets.dart';

import '../../../../core/extensions/context_extension.dart';

class ReaderPreferencesConstants {
  static const List<Map<String, String>> availableFonts = [
    {
      'key': 'indopak',
      'title': 'IndoPak',
      'subtitle': 'Gaya tulisan mushaf standar Asia Selatan / Indonesia',
    },
    {
      'key': 'uthmanic',
      'title': 'Mushaf Madinah (Uthmani)',
      'subtitle': 'Standar Utsmani resmi Kompleks Raja Fahd',
    },
    {
      'key': 'scheherazade',
      'title': 'Scheherazade New',
      'subtitle': 'Khat Naskh modern, tajam dan seimbang',
    },
    {
      'key': 'amiri',
      'title': 'Amiri Quran',
      'subtitle': 'Khat Naskh klasik tebal dan berbobot',
    },
  ];

  static String getFontTitle(String key) {
    for (final font in availableFonts) {
      if (font['key'] == key) return font['title']!;
    }
    return 'IndoPak';
  }

  static String getLocalizedFontTitle(BuildContext context, String key) {
    final l10n = context.l10n;
    return switch (key) {
      'indopak' => l10n.settingsFontIndopakTitle,
      'uthmanic' => l10n.settingsFontUthmanicTitle,
      'scheherazade' => l10n.settingsFontScheherazadeTitle,
      'amiri' => l10n.settingsFontAmiriTitle,
      _ => l10n.settingsFontIndopakTitle,
    };
  }

  static String getLocalizedFontSubtitle(BuildContext context, String key) {
    final l10n = context.l10n;
    return switch (key) {
      'indopak' => l10n.settingsFontIndopakSubtitle,
      'uthmanic' => l10n.settingsFontUthmanicSubtitle,
      'scheherazade' => l10n.settingsFontScheherazadeSubtitle,
      'amiri' => l10n.settingsFontAmiriSubtitle,
      _ => l10n.settingsFontIndopakSubtitle,
    };
  }

  static String getFontSizeLabel(BuildContext context, double size) {
    final l10n = context.l10n;
    if (size <= 30.0) return l10n.settingsFontSizeSmall;
    if (size <= 38.0) return l10n.settingsFontSizeMedium;
    if (size <= 46.0) return l10n.settingsFontSizeLarge;
    return l10n.settingsFontSizeExtraLarge;
  }
}
