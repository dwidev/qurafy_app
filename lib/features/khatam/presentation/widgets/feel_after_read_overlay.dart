import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/colors.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

/// Palet tetap untuk overlay ini: **selalu memakai nilai tema gelap**, apa pun
/// tema aplikasi yang sedang aktif.
///
/// Alasannya struktural, bukan selera: overlay ini duduk di atas barrier
/// `Colors.black` 75% + blur, jadi latarnya gelap permanen. Kalau warnanya ikut
/// tema, di mode terang `colors.accent` berisi `#16A34A` — hijau tua yang di
/// atas latar gelap justru kehilangan kontras, bukan menonjol. Karena itu
/// sumbernya `QurafyColors.dark` (satu sumber kebenaran), bukan hex yang
/// disalin ulang: kalau suatu saat hijau gelap digeser, overlay ikut bergeser.
///
/// Sengaja tidak ada token baru di `QurafyColors` untuk ini — "hijau untuk
/// permukaan yang selalu gelap" bukan peran semantik baru, hanya varian gelap
/// dari aksen yang sudah ada.
QurafyColors get _overlay => QurafyColors.dark;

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

class FeelAfterReadResult {
  final FeelingItem feeling;
  final String? reflectionText;

  const FeelAfterReadResult({required this.feeling, this.reflectionText});
}

/// Full-page minimal overlay with dark backdrop and responsive layout.
/// Step 1: Feeling Selection Grid.
/// Step 2: Smooth slide to Reflection / Curhat input (E2E Encrypted).
class FeelAfterReadOverlay extends StatefulWidget {
  final String durationText;
  final String targetText;
  final String surahRangeText;
  final ValueChanged<FeelAfterReadResult> onComplete;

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
    required ValueChanged<FeelAfterReadResult> onComplete,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'FeelAfterRead',
      barrierColor: Colors.black.withValues(alpha: 0.75),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, anim1, anim2) => FeelAfterReadOverlay(
        durationText: durationText,
        targetText: targetText,
        surahRangeText: surahRangeText,
        onComplete: onComplete,
      ),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curve = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8.0 * curve.value,
            sigmaY: 8.0 * curve.value,
          ),
          child: FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curve),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  State<FeelAfterReadOverlay> createState() => _FeelAfterReadOverlayState();
}

class _FeelAfterReadOverlayState extends State<FeelAfterReadOverlay> {
  final TextEditingController _reflectionController = TextEditingController();
  FeelingItem? _selectedFeeling;
  int _currentPage = 0;
  bool _isSubmitted = false;

  @override
  void dispose() {
    _reflectionController.dispose();
    super.dispose();
  }

  void _onFeelingTapped(FeelingItem feeling) {
    if (_isSubmitted) return;

    setState(() {
      _selectedFeeling = feeling;
      _currentPage = 1;
    });
  }

  void _goToPreviousPage() {
    if (_isSubmitted) return;

    setState(() {
      _currentPage = 0;
    });
  }

  void _submit({bool includeReflection = true}) {
    if (_selectedFeeling == null || _isSubmitted) return;

    setState(() {
      _isSubmitted = true;
    });

    final trimmed = _reflectionController.text.trim();
    final result = FeelAfterReadResult(
      feeling: _selectedFeeling!,
      reflectionText: (includeReflection && trimmed.isNotEmpty)
          ? trimmed
          : null,
    );

    Navigator.of(context).pop();
    widget.onComplete(result);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    // Palet overlay diambil sekali di sini lalu diturunkan ke kedua langkah,
    // bukan di-resolve ulang per widget di dalam grid.
    final overlay = _overlay;

    return Material(
      color: Colors.transparent,
      // Overlay ini berdasar gelap — paksa tema gelap supaya `QfButton`
      // (dan token warna lain) konsisten dengan latar gelapnya.
      child: Theme(
        data: QurafyTheme.dark,
        child: Stack(
          children: [
            // Dismiss tap detector
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (!_isSubmitted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),

            // Main Floating Responsive Card anchored to center-top
            SafeArea(
              child: Align(
                alignment: const Alignment(0.0, -0.15),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    QurafySpacing.space4,
                    QurafySpacing.space2,
                    QurafySpacing.space4,
                    QurafySpacing.space3 + bottomInset,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Navigation Bar (Fixed height, absolute zero layout jump)
                          SizedBox(
                            height: 36.0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Smooth Fade & Scale Back Button
                                AnimatedOpacity(
                                  opacity: _currentPage == 1 ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: AnimatedScale(
                                    scale: _currentPage == 1 ? 1.0 : 0.85,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: IgnorePointer(
                                      ignoring: _currentPage != 1,
                                      child: GestureDetector(
                                        onTap: _goToPreviousPage,
                                        child: Container(
                                          width: 34.0,
                                          height: 34.0,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.12,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              LucideIcons.arrowLeft,
                                              size: 18.0,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Stationary Close Button
                                GestureDetector(
                                  onTap: () {
                                    if (!_isSubmitted) {
                                      Navigator.of(context).pop();
                                    }
                                  },
                                  child: Container(
                                    width: 34.0,
                                    height: 34.0,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        LucideIcons.x,
                                        size: 18.0,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8.0),

                          // Smooth Animated Switcher with TopCenter Alignment
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            layoutBuilder:
                                (
                                  Widget? currentChild,
                                  List<Widget> previousChildren,
                                ) {
                                  return Stack(
                                    alignment: Alignment.topCenter,
                                    children: <Widget>[
                                      ...previousChildren,
                                      ?currentChild,
                                    ],
                                  );
                                },
                            transitionBuilder:
                                (Widget child, Animation<double> animation) {
                                  final isStepTwo =
                                      child.key == const ValueKey('step_two');
                                  final offset = Tween<Offset>(
                                    begin: isStepTwo
                                        ? const Offset(0.12, 0.0)
                                        : const Offset(-0.12, 0.0),
                                    end: Offset.zero,
                                  ).animate(animation);

                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: offset,
                                      child: child,
                                    ),
                                  );
                                },
                            child: _currentPage == 0
                                ? _buildStepOneFeelings(
                                    context,
                                    overlay: overlay,
                                    key: const ValueKey('step_one'),
                                  )
                                : _buildStepTwoReflection(
                                    context,
                                    overlay: overlay,
                                    key: const ValueKey('step_two'),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepOneFeelings(
    BuildContext context, {
    required QurafyColors overlay,
    required Key key,
  }) {
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header: Lora voice wordmark / Alhamdulillah
        const Text(
          'Alhamdulillah',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 28.0,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          'Target tilawah hari ini selesai dibaca',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.0,
            color: Colors.white.withValues(alpha: 0.75),
            height: 1.3,
          ),
        ),
        const SizedBox(height: 14.0),

        // Reading Detail Minimal Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
              width: 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.surahRangeText,
                      style: const TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      widget.targetText,
                      style: TextStyle(
                        fontSize: 11.0,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                height: 24.0,
                width: 1.0,
                color: Colors.white.withValues(alpha: 0.20),
                margin: const EdgeInsets.symmetric(horizontal: 14.0),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    widget.durationText,
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.bold,
                      // Hijau aksen tema gelap — angka durasi tetap terbaca
                      // sebagai penekanan di atas latar gelap overlay.
                      color: overlay.accent,
                    ),
                  ),
                  const SizedBox(height: 2.0),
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

        const SizedBox(height: 18.0),

        // Question prompt
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Bagaimana perasaan hatimu?',
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.70),
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(height: 10.0),

        // 3x3 Feelings Grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8.0,
            crossAxisSpacing: 8.0,
            childAspectRatio: 1.25,
          ),
          itemCount: kFeelings.length,
          itemBuilder: (context, index) {
            final feeling = kFeelings[index];
            final isSelected = _selectedFeeling?.id == feeling.id;

            return GestureDetector(
              onTap: () => _onFeelingTapped(feeling),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  // Latar pilihan: aksen tema gelap 35% — hijau tipis yang tetap
                  // terbaca sebagai "terpilih" tanpa menenggelamkan emoji.
                  color: isSelected
                      ? overlay.accent.withValues(alpha: 0.35)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(
                    color: isSelected
                        ? overlay.accent
                        : Colors.white.withValues(alpha: 0.16),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(feeling.emoji, style: const TextStyle(fontSize: 22.0)),
                    const SizedBox(height: 3.0),
                    Text(
                      feeling.label,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isSelected
                            ? overlay.accent
                            : Colors.white.withValues(alpha: 0.88),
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
    );
  }

  Widget _buildStepTwoReflection(
    BuildContext context, {
    required QurafyColors overlay,
    required Key key,
  }) {
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Selected Feeling Header Pill
        if (_selectedFeeling != null)
          Center(
            child: GestureDetector(
              onTap: _goToPreviousPage,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 6.0,
                ),
                decoration: BoxDecoration(
                  // Alpha dipertahankan apa adanya dari versi hex sebelumnya:
                  // nilainya sudah disetel untuk latar gelap overlay.
                  color: overlay.accent.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(100.0),
                  border: Border.all(
                    color: overlay.accent.withValues(alpha: 0.50),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedFeeling!.emoji,
                      style: const TextStyle(fontSize: 16.0),
                    ),
                    const SizedBox(width: 6.0),
                    Text(
                      'Hati terasa ${_selectedFeeling!.label.toLowerCase()}',
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.bold,
                        color: overlay.accent,
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 13.0,
                      color: overlay.accent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 12.0),

        // Section Title
        const Text(
          'Catatan Refleksi (Curhat)',
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 20.0,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          'Ada yang ingin kamu curahkan atau hikmah dari tilawah hari ini?',
          style: TextStyle(
            fontSize: 12.0,
            color: Colors.white.withValues(alpha: 0.70),
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12.0),

        // Text input card
        TextField(
          controller: _reflectionController,
          maxLines: 3,
          maxLength: 500,
          style: const TextStyle(
            fontSize: 12.5,
            color: Colors.white,
            height: 1.4,
          ),
          cursorColor: overlay.accent,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Tulis refleksi hatimu di sini...',
            hintStyle: TextStyle(
              fontSize: 12.0,
              color: Colors.white.withValues(alpha: 0.35),
              height: 1.4,
            ),
            counterStyle: TextStyle(
              fontSize: 10.0,
              color: Colors.white.withValues(alpha: 0.45),
            ),
            contentPadding: const EdgeInsets.all(12.0),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.08),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: overlay.accent, width: 1.2),
            ),
          ),
        ),
        const SizedBox(height: 2.0),

        // E2E lock notice
        Row(
          children: [
            Icon(LucideIcons.lock, size: 11.0, color: overlay.accent),
            const SizedBox(width: 5.0),
            Expanded(
              child: Text(
                'Dienkripsi E2E — hanya tersimpan aman di perangkatmu',
                style: TextStyle(
                  fontSize: 10.5,
                  color: Colors.white.withValues(alpha: 0.60),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16.0),

        // Actions: Simpan & Selesai OR Lewati
        QfButton(
          onPressed: () => _submit(includeReflection: true),
          variant: QfButtonVariant.primary,
          size: QfButtonSize.lg,
          expand: true,
          label: 'Simpan & Selesai',
        ),
        const SizedBox(height: 6.0),
        Center(
          child: QfButton(
            onPressed: () => _submit(includeReflection: false),
            variant: QfButtonVariant.ghost,
            size: QfButtonSize.md,
            label: 'Lewati Catatan',
          ),
        ),
      ],
    );
  }
}
