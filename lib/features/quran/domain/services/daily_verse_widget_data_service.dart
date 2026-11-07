import 'package:injectable/injectable.dart';

import '../../../../core/services/widget_data_service.dart';

/// Snapshot ayat harian untuk widget pengingat.
///
/// Daftar ayat disimpan di aplikasi supaya widget selalu punya isi tanpa
/// jaringan. Widget memilih satu ayat per hari berdasarkan urutan hari dalam
/// tahun, lalu berganti sendiri setiap tengah malam.
@lazySingleton
class DailyVerseWidgetDataService extends WidgetDataService {
  static const _verses = [
    (
      reference: 'QS. Al-Fatihah 1:1',
      arabic: 'بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ',
      translation: 'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
    ),
    (
      reference: 'QS. Ali ‘Imran 3:139',
      arabic: 'وَلَا تَهِنُوْا وَلَا تَحْزَنُوْا وَاَنْتُمُ الْاَعْلَوْنَ اِنْ كُنْتُمْ مُّؤْمِنِيْنَ',
      translation: 'Dan janganlah kamu lemah dan jangan bersedih hati, karena kamulah yang paling tinggi derajatnya, jika kamu orang beriman.',
    ),
    (
      reference: 'QS. Ar-Ra‘d 13:28',
      arabic: 'اَلَا بِذِكْرِ اللّٰهِ تَطْمَئِنُّ الْقُلُوْبُ',
      translation:
          'Ingatlah, hanya dengan mengingat Allah hati menjadi tenang.',
    ),
    (
      reference: 'QS. Ibrahim 14:7',
      arabic: 'لَئِنْ شَكَرْتُمْ لَاَزِيْدَنَّكُمْ',
      translation: 'Sungguh, jika kamu bersyukur, pasti Aku akan menambah nikmat kepadamu.',
    ),
    (
      reference: 'QS. Al-Anbiya 21:107',
      arabic: 'وَمَآ اَرْسَلْنٰكَ اِلَّا رَحْمَةً لِّلْعٰلَمِيْنَ',
      translation: 'Dan Kami tidak mengutus engkau melainkan untuk menjadi rahmat bagi seluruh alam.',
    ),
    (
      reference: 'QS. Al-Insyirah 94:5',
      arabic: 'فَاِنَّ مَعَ الْعُسْرِ يُسْرًا',
      translation: 'Maka sesungguhnya bersama kesulitan ada kemudahan.',
    ),
    (
      reference: 'QS. At-Talaq 65:3',
      arabic: 'وَمَنْ يَّتَوَكَّلْ عَلَى اللّٰهِ فَهُوَ حَسْبُهٗ',
      translation: 'Dan barangsiapa bertawakal kepada Allah, niscaya Allah akan mencukupkan keperluannya.',
    ),
    (
      reference: 'QS. Al-Hadid 57:4',
      arabic: 'وَهُوَ مَعَكُمْ اَيْنَ مَا كُنْتُمْ',
      translation: 'Dan Dia bersama kamu di mana saja kamu berada.',
    ),
  ];

  Future<void> sync() async {
    await writeSnapshot('updateDailyVerse', {
      'verses': [
        for (final verse in _verses)
          {
            'reference': verse.reference,
            'arabic': verse.arabic,
            'translation': verse.translation,
          },
      ],
    });
  }
}
