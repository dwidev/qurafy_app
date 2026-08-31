import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_verse_card.dart';
import '../widgets/finish_target_button.dart';
import '../widgets/schedule_boundary_lock.dart';

class ReaderPage extends StatefulWidget {
  final String surahName;
  final bool isKhatamMode;

  const ReaderPage({
    super.key,
    this.surahName = 'Al-Baqarah',
    this.isKhatamMode = false,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  bool _isFocusMode = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: ReaderHeaderDelegate(
                surahName: widget.surahName,
                isKhatamMode: widget.isKhatamMode,
                isFocusMode: _isFocusMode,
                statusBarHeight: statusBarHeight,
                onFocusModeToggled: () {
                  setState(() {
                    _isFocusMode = !_isFocusMode;
                  });
                },
              ),
            ),
            SliverPadding(
              padding: QurafySpacing.horizontal4,
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SizedBox(height: QurafySpacing.space2),
                  const QfVerseCard(
                    verseNumber: '21',
                    arabicText: 'يَا أَيُّهَا النَّاسُ اعْبُدُوا رَبَّكُمُ الَّذِي خَلَقَكُمْ وَالَّذِينَ مِنْ قَبْلِكُمْ لَعَلَّكُمْ تَتَّقُونَ',
                    translation: 'Wahai manusia! Sembahlah Tuhanmu yang telah menciptakan kamu dan orang-orang sebelum kamu, agar kamu bertakwa.',
                  ),
                  const QfVerseCard(
                    verseNumber: '22',
                    arabicText: 'الَّذِي جَعَلَ لَكُمُ الْأَرْضَ فِرَاشًا وَالسَّمَاءَ بِنَاءً وَأَنْزَلَ مِنَ السَّمَاءِ مَاءً فَأَخْرَجَ بِهِ مِنَ Thََمَرَاتِ رِزْقًا لَكُمْ ۖ فَلَا تَجْعَلُوا لِلَّهِ أَنْدَادًا وَأَنْتُمْ تَعْلَمُونَ',
                    translation: 'Dialah yang menjadikan bumi sebagai hamparan bagimu dan langit sebagai atap, dan Dialah yang menurunkan air (hujan) dari langit, lalu Dia menghasilkan dengan (hujan) itu buah-buahan sebagai rezeki untukmu. Karena itu janganlah kamu mengadakan sekutu-sekutu bagi Allah, padahal kamu mengetahui.',
                  ),
                  const SizedBox(height: QurafySpacing.space4),

                  // Next day locked verse (In focus mode, we hide tomorrow's sections entirely for distraction-free reading)
                  if (!_isFocusMode) ...[
                    ScheduleBoundaryLock(
                      isLocked: widget.isKhatamMode,
                      child: const QfVerseCard(
                        verseNumber: '31',
                        arabicText: 'وَعَلَّمَ آدَمَ الْأَسْمَاءَ كُلَّهَا ثُمَّ عَرَضَهُمْ عَلَى الْمَلَائِكَةِ فَقَالِ أَنْبِئُونِي بِأَسْمَاءِ هَٰؤُلَاءِ إِنْ كُنْتُمْ صَادِقِينَ',
                        translation: 'Dan Dia ajarkan kepada Adam nama-nama (benda) semuanya, kemudian Dia perlihatkan kepada para malaikat seraya berfirman, "Sebutkan kepada-Ku nama semua (benda) ini, jika kamu yang benar!"',
                        showBottomBorder: false,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space4),
                  ],

                  // Finished Today's Reading Card (Only in Khatam mode)
                  if (widget.isKhatamMode) ...[
                    const FinishTargetButton(),
                    const SizedBox(height: QurafySpacing.space6),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReaderHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String surahName;
  final bool isKhatamMode;
  final bool isFocusMode;
  final double statusBarHeight;
  final VoidCallback onFocusModeToggled;

  ReaderHeaderDelegate({
    required this.surahName,
    required this.isKhatamMode,
    required this.isFocusMode,
    required this.statusBarHeight,
    required this.onFocusModeToggled,
  });

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => isKhatamMode ? minExtent + 110.0 : minExtent;

  @override
  bool shouldRebuild(covariant ReaderHeaderDelegate oldDelegate) {
    return oldDelegate.surahName != surahName ||
        oldDelegate.isKhatamMode != isKhatamMode ||
        oldDelegate.isFocusMode != isFocusMode ||
        oldDelegate.statusBarHeight != statusBarHeight;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    final t = ((shrinkOffset) / (maxExtent - minExtent)).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Stack(
        children: [
          // Back Button
          Positioned(
            top: statusBarHeight + 4,
            left: 4,
            child: IconButton(
              icon: Icon(LucideIcons.chevronLeft, color: colors.ink, size: 24),
              onPressed: () => context.pop(),
            ),
          ),

          // Action Buttons (Focus Mode & Settings)
          if (isKhatamMode)
            Positioned(
              top: statusBarHeight + 4,
              right: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      isFocusMode ? LucideIcons.eyeOff : LucideIcons.eye,
                      color: isFocusMode ? colors.accent : colors.ink,
                      size: 20,
                    ),
                    onPressed: onFocusModeToggled,
                    tooltip: isFocusMode
                        ? 'Matikan Focus Mode'
                        : 'Aktifkan Focus Mode',
                  ),
                  IconButton(
                    icon: Icon(
                      LucideIcons.settings,
                      color: colors.ink,
                      size: 20,
                    ),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

          if (!isKhatamMode)
            // Mode Surah biasa: Center title
            Positioned(
              top: statusBarHeight + 16,
              left: 56,
              right: 56,
              child: Center(
                child: Text(
                  surahName,
                  style: typography.fontVoice.copyWith(
                    color: colors.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else ...[
            // Center header label: "MODE KHATAM · HARI 3" (Expanded only)
            Positioned(
              top: statusBarHeight + 18,
              left: 56,
              right: 56,
              child: Center(
                child: Opacity(
                  opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
                  child: Text(
                    'MODE KHATAM · HARI 3',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),

            // Collapsing / Sliding Target Title
            Positioned(
              left: _lerp(72, 56, t),
              top: _lerp(minExtent + 20, statusBarHeight + 16, t),
              child: Text(
                'Al-Baqarah 21 → 30',
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.bold,
                  fontSize: _lerp(16, 14, t),
                ),
              ),
            ),

            // Left Target Icon & "TARGET HARI INI" Label (Expanded only)
            Positioned(
              left: 16,
              top: minExtent + 12,
              child: Opacity(
                opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.target,
                    color: colors.accent,
                    size: 20,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 72,
              top: minExtent + 6,
              child: Opacity(
                opacity: (1.0 - t * 2.0).clamp(0.0, 1.0),
                child: Text(
                  'TARGET HARI INI',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),

            // Timer Pill: sliding from right of card to before settings button
            Positioned(
              right: _lerp(16, 84, t), // adjusted for the eye button icon
              top: _lerp(minExtent + 12, statusBarHeight + 12, t),
              child: Transform.scale(
                scale: _lerp(1.0, 0.85, t),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '04:12',
                        style: typography.caption.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Progress Bar: transitions to a thin line at the bottom
            Positioned(
              left: _lerp(16, 0, t),
              right: _lerp(16, 0, t),
              top: _lerp(minExtent + 64, minExtent - _lerp(6, 3, t), t),
              child: Container(
                height: _lerp(6, 3, t),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    t > 0.8 ? 0 : QurafySpacing.radiusPill,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: LinearProgressIndicator(
                  value: 0.4,
                  backgroundColor: colors.edgeSoft,
                  color: colors.accent,
                  minHeight: _lerp(6, 3, t),
                ),
              ),
            ),

            // Progress Labels below Progress Bar (Expanded only)
            Positioned(
              left: 16,
              right: 16,
              top: minExtent + 80,
              child: Opacity(
                opacity: (1.0 - t * 3.0).clamp(0.0, 1.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ayat 21 dari 30',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      '40% selesai',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
