import '../../domain/entities/share_card_data.dart';
import '../../domain/entities/share_card_stat.dart';

/// Data contoh untuk menilai seluruh gaya tanpa jaringan.
const ShareCardVerseData kDemoShareCardVerse = ShareCardVerseData(
  surahName: 'Al-Insyirah',
  surahNameArabic: 'الشرح',
  surahNumber: '94',
  verseLabel: '5–6',
  arabicText: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
  translation:
      'Maka sesungguhnya bersama kesulitan ada kemudahan. '
      'Sesungguhnya bersama kesulitan ada kemudahan.',
  positionLabel: 'Hal 596 · Juz 30',
  dateLabel: '12 November 2026',
);

const ShareCardSessionData kDemoShareCardSession = ShareCardSessionData(
  surahName: 'Al-Insyirah',
  surahNameArabic: 'الشرح',
  surahNumber: '94',
  verseLabel: '5–6',
  sessionRange: 'Al-Insyirah 5 → Al-Insyirah 6',
  stats: [
    ShareCardStat('25', 'menit'),
    ShareCardStat('4', 'halaman'),
    ShareCardStat('12', 'hari beruntun'),
  ],
  positionLabel: 'Hal 596 · Juz 30',
  sourceLabel: 'QS. Al-Insyirah · 94:5–6',
  dateLabel: '12 November 2026',
);
