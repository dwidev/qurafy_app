import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';

class FeelingItem {
  final String id;
  final String emoji;
  final String label;

  const FeelingItem({
    required this.id,
    required this.emoji,
    required this.label,
  });
}

const List<FeelingItem> kFeelings = [
  FeelingItem(id: 'peaceful', emoji: '🕊️', label: 'Tenang'),
  FeelingItem(id: 'grateful', emoji: '🤲', label: 'Syukur'),
  FeelingItem(id: 'happy', emoji: '💖', label: 'Bahagia'),
  FeelingItem(id: 'moved', emoji: '🥺', label: 'Haru'),
  FeelingItem(id: 'reflective', emoji: '🌿', label: 'Teduh'),
  FeelingItem(id: 'inspired', emoji: '✨', label: 'Semangat'),
  FeelingItem(id: 'devoted', emoji: '🕯️', label: 'Khusyuk'),
  FeelingItem(id: 'calm', emoji: '🌸', label: 'Damai'),
  FeelingItem(id: 'relieved', emoji: '🤍', label: 'Lega'),
];

/// Full-page minimal overlay with 70% dark backdrop, floating typography,
/// and a 3x3 feeling selection grid.
class FeelAfterReadOverlay extends StatefulWidget {
  final String durationText;
  final String targetText;
  final String surahRangeText;
  final ValueChanged<FeelingItem> onComplete;

  const FeelAfterReadOverlay({
    super.key,
    required this.durationText,
    required this.targetText,
    required this.surahRangeText,
    required this.onComplete,
  });

  static Future<void> show(
    BuildContext context, {
    required String durationText,
    required String targetText,
    required String surahRangeText,
    required ValueChanged<FeelingItem> onComplete,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'FeelAfterRead',
      barrierColor: Colors.black.withValues(alpha: 0.70),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (ctx, anim1, anim2) => FeelAfterReadOverlay(
        durationText: durationText,
        targetText: targetText,
        surahRangeText: surahRangeText,
        onComplete: onComplete,
      ),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
    );
  }

  @override
  State<FeelAfterReadOverlay> createState() => _FeelAfterReadOverlayState();
}

class _FeelAfterReadOverlayState extends State<FeelAfterReadOverlay> {
  FeelingItem? _selectedFeeling;
  bool _isSubmitted = false;

  void _onFeelingTapped(FeelingItem feeling) {
    if (_isSubmitted) return;

    setState(() {
      _selectedFeeling = feeling;
      _isSubmitted = true;
    });

    Navigator.of(context).pop();
    widget.onComplete(feeling);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Dismiss tap detector
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!_isSubmitted) Navigator.of(context).pop();
              },
            ),
          ),

          // Main Floating Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: QurafySpacing.space4,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Dismiss button at top right
                      Align(
                        alignment: Alignment.topRight,
                        child: GestureDetector(
                          onTap: () {
                            if (!_isSubmitted) Navigator.of(context).pop();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              LucideIcons.x,
                              size: 18,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Header Typography: Lora voice wordmark / Alhamdulillah
                      const Text(
                        'Alhamdulillah',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Lora',
                          fontSize: 30.0,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Target tilawah hari ini selesai dibaca',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Colors.white.withValues(alpha: 0.75),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Reading Detail Minimal Pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.surahRangeText,
                                  style: const TextStyle(
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.targetText,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.white.withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              height: 26,
                              width: 1,
                              color: Colors.white.withValues(alpha: 0.20),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  widget.durationText,
                                  style: const TextStyle(
                                    fontSize: 14.0,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF4ADE80),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Durasi',
                                  style: TextStyle(
                                    fontSize: 11.0,
                                    color: Colors.white.withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Question prompt
                      Text(
                        'Bagaimana perasaan hatimu?',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.60),
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3x3 Feelings Grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.15,
                            ),
                        itemCount: kFeelings.length,
                        itemBuilder: (context, index) {
                          final feeling = kFeelings[index];
                          final isSelected = _selectedFeeling?.id == feeling.id;

                          return GestureDetector(
                            onTap: () => _onFeelingTapped(feeling),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF16A34A)
                                          .withValues(alpha: 0.35)
                                    : Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white.withValues(alpha: 0.18),
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    feeling.emoji,
                                    style: const TextStyle(fontSize: 24.0),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    feeling.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? const Color(0xFF4ADE80)
                                          : Colors.white.withValues(
                                              alpha: 0.88,
                                            ),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
