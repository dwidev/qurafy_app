import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/router/app_navigator.dart';

/// `groupReaderUrl` merakit query untuk pembaca grup. Yang dijaga di sini:
/// posisi lanjutan sesi (`RelaySlot.resumeFrom`, §3.20.0) dikirim sebagai
/// `resumeSurah/resumeVerse/...` **dan** dipakai sebagai posisi awal efektif,
/// tanpa mengubah rentang porsi (start/end asli tetap terkirim untuk porsi).
void main() {
  group('AppNavigator.groupReaderUrl', () {
    test('tanpa resume: posisi awal = awal porsi, tanpa query resume', () {
      final url = AppNavigator.groupReaderUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
      );

      expect(url, contains('isGroup=true'));
      expect(url, contains('groupId=grp-1'));
      expect(url, contains('slotId=slot-3'));
      expect(url, contains('startSurah=2'));
      expect(url, contains('startVerse=41'));
      expect(url, contains('startPage=5'));
      expect(url, isNot(contains('resumeSurah')));
      expect(url, isNot(contains('resumeVerse')));
    });

    test('dengan resume: posisi awal memakai resume + query resume ada', () {
      final url = AppNavigator.groupReaderUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        resumeSurah: 2,
        resumeVerse: 50,
        resumePage: 6,
        resumeJuz: 1,
      );

      // Posisi awal efektif = resume, bukan awal porsi.
      expect(url, contains('startSurah=2'));
      expect(url, contains('startVerse=50'));
      expect(url, contains('startPage=6'));
      expect(url, contains('resumeSurah=2'));
      expect(url, contains('resumeVerse=50'));
      expect(url, contains('resumePage=6'));
      expect(url, contains('resumeJuz=1'));
      // Rentang porsi asli tetap dikirim utuh.
      expect(url, contains('endSurah=2'));
      expect(url, contains('endVerse=60'));
    });

    test('resume tanpa page: jatuh ke startPage', () {
      final url = AppNavigator.groupReaderUrl(
        groupId: 'grp-1',
        slotId: 'slot-3',
        title: 'Al-Fatihah 1 – 7',
        startSurah: 1,
        startVerse: 1,
        endSurah: 1,
        endVerse: 7,
        startPage: 1,
        resumeSurah: 1,
        resumeVerse: 4,
      );

      expect(url, contains('resumePage=1'));
      expect(url, isNot(contains('resumeJuz')));
    });
  });
}
