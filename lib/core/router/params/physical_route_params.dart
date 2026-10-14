// physical_timer_params.dart

import '../../data/quran_data.dart';
import '../../widgets/physical/physical_timer_shell.dart';

class PhysicalTimerParams {
  final bool isFocus;
  final String scheduleId;
  final int startSurah;
  final int startVerse;
  final int startPage;
  final int endSurah;
  final int endVerse;
  final int endPage;
  final int juz;
  final int dayNumber;
  final int totalDays;
  final String planTitle;
  final String targetTitle;

  /// Nama surah (Indonesia & Arab) untuk posisi awal/akhir, diambil dari data
  /// lokal `quran_data` saat parsing sehingga `SaveContext` terkirim lengkap —
  /// tanpa perlu mengosongkan `surahNameId`/`surahNameArabic`.
  final String startSurahNameId;
  final String startSurahNameArabic;
  final String endSurahNameId;
  final String endSurahNameArabic;

  const PhysicalTimerParams({
    required this.isFocus,
    required this.scheduleId,
    required this.startSurah,
    required this.startVerse,
    required this.startPage,
    required this.endSurah,
    required this.endVerse,
    required this.endPage,
    required this.juz,
    required this.dayNumber,
    required this.totalDays,
    required this.planTitle,
    required this.targetTitle,
    this.startSurahNameId = '',
    this.startSurahNameArabic = '',
    this.endSurahNameId = '',
    this.endSurahNameArabic = '',
  });

  /// Parse dari query parameters GoRouter.
  /// Return null kalau ada data wajib yang hilang / tidak valid.
  static PhysicalTimerParams? tryParse(Map<String, String> params) {
    final scheduleId = params['scheduleId'];
    final startSurah = int.tryParse(params['startSurah'] ?? '');
    final startVerse = int.tryParse(params['startVerse'] ?? '');
    final startPage = int.tryParse(params['startPage'] ?? '');
    final endSurah = int.tryParse(params['endSurah'] ?? '');
    final endVerse = int.tryParse(params['endVerse'] ?? '');
    final endPage = int.tryParse(params['endPage'] ?? '');
    final juz = int.tryParse(params['juz'] ?? '');
    final dayNumber = int.tryParse(params['dayNumber'] ?? '');
    final totalDays = int.tryParse(params['totalDays'] ?? '');
    final planTitle = params['planTitle'];
    final targetTitle = params['targetTitle'];

    if (scheduleId == null || scheduleId.trim().isEmpty) return null;
    if (startSurah == null || startSurah < 1 || startSurah > 114) return null;
    if (endSurah == null || endSurah < 1 || endSurah > 114) return null;
    if (startVerse == null || startVerse < 1) return null;
    if (endVerse == null || endVerse < 1) return null;
    if (endPage == null || endPage < 1) return null;
    if (dayNumber == null || dayNumber < 1) return null;
    if (totalDays == null || totalDays < 1) return null;
    if (dayNumber > totalDays) return null;
    if (planTitle == null || planTitle.trim().isEmpty) return null;
    if (targetTitle == null || targetTitle.trim().isEmpty) return null;

    final validOrder =
        endSurah > startSurah ||
        (endSurah == startSurah && endVerse >= startVerse);
    if (!validOrder) return null;

    // Nama surah diambil dari data lokal (bukan query) supaya posisi yang
    // dikirim ke backend lengkap: `surahNameId` (Indonesia) & `surahNameArabic`.
    final startSurahData = quranSurahs[startSurah - 1];
    final endSurahData = quranSurahs[endSurah - 1];

    return PhysicalTimerParams(
      isFocus: params['focus'] == 'true',
      scheduleId: scheduleId,
      startSurah: startSurah,
      startVerse: startVerse,
      startPage: startPage != null && startPage >= 1 ? startPage : endPage,
      endSurah: endSurah,
      endVerse: endVerse,
      endPage: endPage,
      juz: juz != null && juz >= 1 ? juz : 1,
      dayNumber: dayNumber,
      totalDays: totalDays,
      planTitle: planTitle,
      targetTitle: targetTitle,
      startSurahNameId: startSurahData.name,
      startSurahNameArabic: startSurahData.arabicName,
      endSurahNameId: endSurahData.name,
      endSurahNameArabic: endSurahData.arabicName,
    );
  }

  /// Konversi ke [PhysicalTimerSession] — konfigurasi yang dibaca shell fisik.
  ///
  /// Pemetaan 1:1 ini dulu tinggal sebagai helper privat di berkas router;
  /// dipindah ke sini karena murni soal params, bukan rute.
  PhysicalTimerSession toSession() {
    return PhysicalTimerSession(
      sessionId: scheduleId,
      startSurah: startSurah,
      startVerse: startVerse,
      startPage: startPage,
      endSurah: endSurah,
      endVerse: endVerse,
      endPage: endPage,
      juz: juz,
      dayNumber: dayNumber,
      totalDays: totalDays,
      planTitle: planTitle,
      targetTitle: targetTitle,
      startSurahNameId: startSurahNameId,
      startSurahNameArabic: startSurahNameArabic,
      endSurahNameId: endSurahNameId,
      endSurahNameArabic: endSurahNameArabic,
    );
  }
}
