import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_verse_card.dart';
import '../widgets/finish_target_button.dart';
import '../widgets/schedule_boundary_lock.dart';

class ReaderPage extends StatelessWidget {
  const ReaderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
          color: colors.ink,
        ),
        title: Text(
          'Al-Baqarah',
          style: typography.fontVoice.copyWith(
            color: colors.ink,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: colors.surface,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1)),
      ),
      body: ListView(
        padding: QurafySpacing.horizontal4,
        children: [
          const QfVerseCard(
            verseNumber: '202',
            arabicText: 'أُولَٰئِكَ لَهُمْ نَصِيبٌ مِمَّا كَسَبُوا ۚ وَاللَّهُ سَرِيعُ الْحِسَابِ',
            translation: 'Mereka itulah yang memperoleh bagian dari apa yang telah mereka kerjakan; dan Allah sangat cepat perhitungan-Nya.',
          ),
          const QfVerseCard(
            verseNumber: '203',
            arabicText: 'وَاذْكُرُوا اللَّهَ فِي أَيَّامٍ مَعْدُودَاتٍ ۚ فَمَنْ تَعَجَّلَ فِي يَوْمَيْنِ فَلَا إِثْمَ عَلَيْهِ وَمَنْ تَأَخَّرَ  فَلَا إِثْمَ عَلَيْهِ ۚ لِمَنِ اتَّقَىٰ ۗ وَاتَّقُوا اللَّهَ وَاعْلَمُوا أَنَّكُمْ إِلَيْهِ تُحْشَرُونَ',
            translation: 'Dan berzikirlah kepada Allah pada hari-hari yang telah ditentukan. Barangsiapa mempercepat (meninggalkan Mina) dalam dua hari, maka tidak ada dosa baginya; dan barangsiapa mengakhirkannya, tidak ada dosa pula baginya, bagi orang yang bertakwa. Dan bertakwalah kepada Allah, dan ketahuilah bahwa kamu akan dikumpulkan kepada-Nya.',
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Next day locked verse
          const ScheduleBoundaryLock(
            isLocked: true,
            child: QfVerseCard(
              verseNumber: '204',
              arabicText: 'وَمِنَ النَّاسِ مَنْ يُعْجِبُكَ قَوْلُهُ فِي الْحَيَاةِ الدُّنْيَا وَيُشْهِدُ اللَّهَ عَلَىٰ مَا فِي قَلْبِهِ وَهُوَ أَلَدُّ الْخِصَامِ',
              translation: 'Dan di antara manusia ada orang yang ucapannya tentang kehidupan dunia menarik hatimu, dan dipersaksikan-Nya kepada Allah (kebenaran) isi hatinya, padahal ia adalah penantang yang paling keras.',
              showBottomBorder: false,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Finished Today's Reading Card (Image #1 match)
          FinishTargetButton(),
          const SizedBox(height: QurafySpacing.space6),
        ],
      ),
    );
  }
}
