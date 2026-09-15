class ReaderPreferencesConstants {
  static const List<Map<String, String>> availableFonts = [
    {
      'key': 'uthmanic',
      'title': 'Mushaf Madinah',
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
    {
      'key': 'indopak',
      'title': 'IndoPak',
      'subtitle': 'Gaya tulisan mushaf standar Asia Selatan',
    },
  ];

  static const List<Map<String, String>> availableReciters = [
    {
      'id': 'alafasy',
      'name': 'Mishary Rashid Alafasy',
      'style': 'Murattal Standar Hafs',
      'sampleAyah': 'QS. Al-Fatihah : 1-2',
    },
    {
      'id': 'hussary',
      'name': 'Mahmoud Khalil Al-Hussary',
      'style': 'Murattal Tajwid Presisi',
      'sampleAyah': 'QS. Al-Fatihah : 1-2',
    },
    {
      'id': 'sudais',
      'name': 'Abdul Rahman Al-Sudais',
      'style': 'Imam Masjidil Haram Makkah',
      'sampleAyah': 'QS. Al-Fatihah : 1-2',
    },
    {
      'id': 'ghamdi',
      'name': 'Saad Al-Ghamdi',
      'style': 'Murattal Irama Khusyuk',
      'sampleAyah': 'QS. Al-Fatihah : 1-2',
    },
    {
      'id': 'dosari',
      'name': 'Yasser Al-Dosari',
      'style': 'Imam Masjidil Haram Makkah',
      'sampleAyah': 'QS. Al-Fatihah : 1-2',
    },
    {
      'id': 'shatri',
      'name': 'Abu Bakr Al-Shatri',
      'style': 'Murattal Tartil Tenang',
      'sampleAyah': 'QS. Al-Fatihah : 1-2',
    },
  ];

  static String getFontTitle(String key) {
    for (final font in availableFonts) {
      if (font['key'] == key) return font['title']!;
    }
    return 'Mushaf Madinah';
  }

  static String getFontSizeLabel(double size) {
    if (size <= 30.0) return 'Kecil';
    if (size <= 38.0) return 'Sedang';
    if (size <= 46.0) return 'Besar';
    return 'Ekstra Besar';
  }

  static String getReciterName(String id) {
    for (final r in availableReciters) {
      if (r['id'] == id) return r['name']!;
    }
    return 'Mishary Rashid Alafasy';
  }
}
