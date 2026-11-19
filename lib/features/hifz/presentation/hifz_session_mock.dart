import 'dart:async';
import 'dart:math' as math;

import 'hifz_session_engine.dart';

/// Data ayat & mesin tiruan untuk sesi hafalan.
///
/// shortcut: seluruh isi hardcoded & tanpa jaringan. Diganti data nyata
/// (repository + API) dan mesin suara/ASR sungguhan saat integrasi dimulai.

/// Kata-kata Al-Fatihah 1–3 (Uthmani), per ayat.
const Map<int, List<String>> _fatihahWords = {
  1: ['بِسْمِ', 'اللَّهِ', 'الرَّحْمَٰنِ', 'الرَّحِيمِ'],
  2: ['الْحَمْدُ', 'لِلَّهِ', 'رَبِّ', 'الْعَالَمِينَ'],
  3: ['الرَّحْمَٰنِ', 'الرَّحِيمِ'],
};

/// Kembalikan daftar kata untuk satu ayat. Jatuh ke ayat 1 bila rentang tidak
/// tersedia di data tiruan.
List<String> sessionVerseWords(int surahId, int ayah) {
  if (surahId == 1) return _fatihahWords[ayah] ?? _fatihahWords[1]!;
  if (surahId == 67) return hifzMulkVerse(ayah).split(' ');
  return _fatihahWords[1]!;
}

/// Ayat Al-Mulk (1–7) untuk fallback surah 67, dari data dummy yang sudah ada.
String hifzMulkVerse(int ayah) {
  const verses = <int, String>{
    1: 'تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ',
    2: 'الَّذِي خَلَقَ الْمَوْتَ وَالْحَيَاةَ لِيَبْلُوَكُمْ أَيُّكُمْ أَحْسَنُ عَمَلًا وَهُوَ الْعَزِيزُ الْغَفُورُ',
    3: 'الَّذِي خَلَقَ سَبْعَ سَمَاوَاتٍ طِبَاقًا مَا تَرَىٰ فِي خَلْقِ الرَّحْمَٰنِ مِنْ تَفَاوُتٍ فَارْجِعِ الْبَصَرَ هَلْ تَرَىٰ مِنْ فُطُورٍ',
    4: 'ثُمَّ ارْجِعِ الْبَصَرَ كَرَّتَيْنِ يَنْقَلِبْ إِلَيْكَ الْبَصَرُ خَاسِئًا وَهُوَ حَسِيرٌ',
    5: 'وَلَقَدْ زَيَّنَّا السَّمَاءَ الدُّنْيَا بِمَصَابِيحَ وَجَعَلْنَاهَا رُجُومًا لِلشَّيَاطِينِ وَأَعْتَدْنَا لَهُمْ عَذَابَ السَّعِيرِ',
    6: 'وَلِلَّذِينَ كَفَرُوا بِرَبِّهِمْ عَذَابُ جَهَنَّمَ وَبِئْسَ الْمَصِيرُ',
    7: 'إِذَا أُلْقُوا فِيهَا سَمِعُوا لَهَا شَهِيقًا وَهِيَ تَفُورُ',
  };
  return verses[ayah] ?? verses[1]!;
}

/// Pemutar audio tiruan: menyorot kata berjalan tiap ~500ms tanpa suara.
class MockAudioEngine implements HifzAudioEngine {
  Timer? _timer;

  @override
  Future<void> play({
    required int wordCount,
    required int startIndex,
    required double speed,
    required void Function(int index) onWord,
    required void Function() onDone,
  }) async {
    await stop();
    var index = startIndex;
    final interval = (500.0 / speed).round();
    _timer = Timer.periodic(Duration(milliseconds: interval), (timer) {
      if (index >= wordCount) {
        timer.cancel();
        onDone();
        return;
      }
      onWord(index);
      index++;
    });
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
  }
}

/// Perekam tiruan: 3 detik merekam, sebentar memproses, lalu hasil per kata
/// muncul satu per satu tiap ~400ms dengan 1–2 kata salah atau terlewat.
class MockRecorder implements HifzRecorder {
  final math.Random _random = math.Random();
  Timer? _timer;

  @override
  Future<void> start({
    required int wordCount,
    required void Function(MicPhase phase) onPhase,
    required void Function(int index, RecitationWordStatus status) onWord,
    required void Function() onDone,
  }) async {
    onPhase(MicPhase.recording);
    await Future<void>.delayed(const Duration(milliseconds: 3000));

    onPhase(MicPhase.processing);
    await Future<void>.delayed(const Duration(milliseconds: 600));

    final statuses = _generateStatuses(wordCount);
    var index = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (index >= wordCount) {
        timer.cancel();
        onDone();
        return;
      }
      onWord(index, statuses[index]);
      index++;
    });
  }

  @override
  Future<void> cancel() async {
    _timer?.cancel();
    _timer = null;
  }

  List<RecitationWordStatus> _generateStatuses(int wordCount) {
    final statuses = List<RecitationWordStatus>.filled(
      wordCount,
      RecitationWordStatus.correct,
    );
    if (wordCount == 0) return statuses;

    final wrongIndex = _random.nextInt(wordCount);
    statuses[wrongIndex] = RecitationWordStatus.incorrect;

    if (wordCount >= 4) {
      var skippedIndex = _random.nextInt(wordCount);
      while (skippedIndex == wrongIndex) {
        skippedIndex = _random.nextInt(wordCount);
      }
      statuses[skippedIndex] = RecitationWordStatus.skipped;
    }

    return statuses;
  }
}
