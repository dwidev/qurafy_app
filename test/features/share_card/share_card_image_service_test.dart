import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/share_card/presentation/services/share_card_image_service.dart';
import 'package:qurafy_app/features/share_card/presentation/share_card_data.dart';

void main() {
  final service = ShareCardImageService();
  final verse = ShareCardVerseData(
    surahName: 'Al-Baqarah',
    surahNameArabic: 'البقرة',
    surahNumber: '2',
    verseLabel: '255',
    arabicText: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ',
    translation: 'Allah, tidak ada tuhan selain Dia.',
    positionLabel: 'Juz 3',
    dateLabel: '13 Nov 2026',
  );

  test('nama file kartu ayat jadi slug tanpa tanda baca', () {
    expect(service.fileName(verse), 'qurafy-qs-al-baqarah-2-255');
  });

  test('nama file tetap terisi saat label sumber kosong', () {
    final session = ShareCardSessionData(
      sourceLabel: '· ·',
      dateLabel: '13 Nov 2026',
    );
    expect(service.fileName(session), 'qurafy-kartu');
  });

  test('sudut rata penuh tidak membulatkan kanvas', () {
    expect(ShareCardCorners.rounded.canvasRadius, 18.0);
    expect(ShareCardCorners.flat.canvasRadius, 0.0);
  });
}
