import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_verse_card.dart';
import '../../../khatam/domain/entities/reading_position.dart';
import '../../../khatam/domain/repositories/khatam_repository.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_bloc.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_event.dart';
import '../../../khatam/presentation/bloc/today_schedule/today_schedule_state.dart';
import '../widgets/finish_target_button.dart';
import '../widgets/schedule_boundary_lock.dart';

class ReaderPage extends StatefulWidget {
  final String surahName;
  final int chapterNumber;
  final String? scheduleId;
  final bool isKhatamMode;
  final bool initialFocusMode;

  const ReaderPage({
    super.key,
    this.surahName = 'Al-Baqarah',
    this.chapterNumber = 2,
    this.scheduleId,
    this.isKhatamMode = false,
    this.initialFocusMode = false,
  });

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late bool _isFocusMode;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _isFocusMode = widget.initialFocusMode;
  }

  Future<bool?> _showExitConfirmDialog(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.edge, width: 1),
        ),
        title: Text(
          'Matikan Focus Mode?',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Keluar sekarang akan menonaktifkan simulasi penguncian sistem dan menghentikan timer fokus.',
          style: typography.body.copyWith(color: colors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Batal',
              style: typography.body.copyWith(color: colors.muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Keluar & Matikan',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onFinishTargetPressed(BuildContext blocContext) {
    final scheduleId = widget.scheduleId;
    if (scheduleId == null || scheduleId.isEmpty) {
      context.pop();
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    blocContext.read<TodayScheduleBloc>().add(
      CompleteTodayScheduleEvent(
        CompleteScheduleParams(
          scheduleId: scheduleId,
          endPosition: const ReadingPosition(page: 21, surah: 2, verse: 30),
          endedAt: DateTime.now().toUtc().toIso8601String(),
          durationSeconds: 900,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<TodayScheduleBloc>(),
      child: Builder(builder: (blocContext) => _buildView(blocContext)),
    );
  }

  Widget _buildView(BuildContext blocContext) {
    final colors = context.colors;
    final typography = context.typography;
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    final mainContent = CustomScrollView(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: ReaderHeaderDelegate(
            surahName: widget.surahName,
            isKhatamMode: widget.isKhatamMode,
            isFocusMode: _isFocusMode,
            statusBarHeight: _isFocusMode ? 0 : statusBarHeight,
            onBackPressed: () async {
              if (_isFocusMode) {
                final confirm = await _showExitConfirmDialog(context);
                if (confirm == true && mounted) {
                  context.pop();
                }
              } else {
                context.pop();
              }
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
                arabicText: 'الَّذِي جَعَلَ لَكُمُ الْأَرْضَ فِرَاشًا وَالسَّمَاءَ بِنَاءً وَأَنْzَالْ مِنَ Sَّمَاءِ مَاءً فَأَخْرَجَ بِهِ مِنَ Thََمَرَاتِ رِzْقًا لَكُمْ ۖ فَلَا تَجْcَلُوا لِلَّهِ أَنْدَادًا وَأَنْتُمْ تَعْلَمُونَ',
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
                FinishTargetButton(
                  isLoading: _isSubmitting,
                  onPressed: () => _onFinishTargetPressed(blocContext),
                ),
                const SizedBox(height: QurafySpacing.space6),
              ],
            ]),
          ),
        ),
      ],
    );

    return PopScope(
      canPop: !_isFocusMode,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final confirm = await _showExitConfirmDialog(context);
        if (confirm == true && mounted) {
          context.pop();
        }
      },
      child: BlocListener<TodayScheduleBloc, TodayScheduleState>(
        listener: (context, state) {
          if (state is TodayScheduleLoading) {
            if (_isSubmitting) {
              QfLoadingDialog.show(context);
            }
          } else if (state is TodayScheduleCompleteSuccess) {
            if (_isSubmitting) {
              _isSubmitting = false;
              QfLoadingDialog.hide(context);
              context.pop();
            }
          } else if (state is TodayScheduleError) {
            if (_isSubmitting) {
              _isSubmitting = false;
              QfLoadingDialog.hide(context);
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(state.message)));
            }
          }
        },
        child: Scaffold(
          backgroundColor: colors.paper,
          body: SafeArea(
            top: false,
            child: _isFocusMode
                ? Column(
                    children: [
                      Container(
                        color: colors.accent,
                        padding: EdgeInsets.only(
                          top: statusBarHeight + 6,
                          bottom: 8,
                        ),
                        width: double.infinity,
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.lock,
                                color: colors.onAccent,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'FOCUS MODE ACTIVE',
                                style: typography.caption.copyWith(
                                  color: colors.onAccent,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(child: mainContent),
                    ],
                  )
                : mainContent,
          ),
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
  final VoidCallback onBackPressed;

  ReaderHeaderDelegate({
    required this.surahName,
    required this.isKhatamMode,
    required this.isFocusMode,
    required this.statusBarHeight,
    required this.onBackPressed,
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
              onPressed: onBackPressed,
            ),
          ),

          // Action Buttons (Settings)
          if (isKhatamMode)
            Positioned(
              top: statusBarHeight + 4,
              right: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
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
              right: _lerp(16, 48, t), // adjusted because eye icon is removed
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
