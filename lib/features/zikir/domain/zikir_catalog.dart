import 'entities/zikir_reading.dart';
import 'entities/zikir_target.dart';

/// Bacaan yang bisa dipilih. Teks Arab sengaja pendek agar muat sebaris.
const List<ZikirReading> kZikirReadings = [
  ZikirReading(
    arabic: 'سُبْحَانَ اللَّهِ',
    latin: 'Subhanallah',
    meaning: 'Maha Suci Allah',
  ),
  ZikirReading(
    arabic: 'الْحَمْدُ لِلَّهِ',
    latin: 'Alhamdulillah',
    meaning: 'Segala puji bagi Allah',
  ),
  ZikirReading(
    arabic: 'اللَّهُ أَكْبَرُ',
    latin: 'Allahu Akbar',
    meaning: 'Allah Maha Besar',
  ),
  ZikirReading(
    arabic: 'لَا إِلَٰهَ إِلَّا اللَّهُ',
    latin: 'La ilaha illallah',
    meaning: 'Tiada tuhan selain Allah',
  ),
  ZikirReading(
    arabic: 'أَسْتَغْفِرُ اللَّهَ',
    latin: 'Astaghfirullah',
    meaning: 'Aku memohon ampun kepada Allah',
  ),
  ZikirReading(
    arabic: 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    latin: 'La haula wa la quwwata illa billah',
    meaning: 'Tiada daya tanpa pertolongan Allah',
  ),
  ZikirReading(
    arabic: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
    latin: "Allahumma shalli 'ala Muhammad",
    meaning: 'Shalawat untuk Nabi Muhammad',
  ),
  ZikirReading(
    arabic: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ',
    latin: "Subhanallahi wa bihamdihi subhanallahil 'adzim",
    meaning: 'Dua kalimat ringan di lisan, berat di timbangan',
  ),
  ZikirReading(
    arabic: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    latin: "Hasbunallah wa ni'mal wakil",
    meaning: 'Cukuplah Allah, sebaik-baik pelindung',
  ),
];

/// Pilihan target hitungan di mode bebas.
const List<ZikirTarget> kZikirTargets = [
  ZikirTarget(label: '33', value: 33),
  ZikirTarget(label: '99', value: 99),
  ZikirTarget(label: 'Bebas', value: 0),
];
