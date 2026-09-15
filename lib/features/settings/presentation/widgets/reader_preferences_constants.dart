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

  static String getFontSizeLabel(double size) {
    if (size <= 30.0) return 'Kecil';
    if (size <= 38.0) return 'Sedang';
    if (size <= 46.0) return 'Besar';
    return 'Ekstra Besar';
  }
}
