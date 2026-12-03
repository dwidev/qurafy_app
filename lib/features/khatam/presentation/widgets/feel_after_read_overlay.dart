import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

/// Palet tetap untuk overlay ini: **selalu memakai nilai tema gelap**, apa pun
/// tema aplikasi yang sedang aktif.
///
/// Alasannya struktural, bukan selera: overlay ini duduk di atas barrier
/// gelap 75% + blur, jadi latarnya gelap permanen. Kalau warnanya ikut tema,
/// panel akan berubah terang di mode terang dan kontras teksnya pecah.
///
/// Panel tidak memakai kartu besar: konten duduk langsung di atas latar yang
/// diburamkan, dan tiap pilihan perasaan berdiri sendiri sebagai kartu kecil.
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
  FeelingItem(id: 'peaceful', emoji: '🕊️', label: 'Peaceful'),
  FeelingItem(id: 'grateful', emoji: '🤲', label: 'Grateful'),
  FeelingItem(id: 'happy', emoji: '💖', label: 'Happy'),
  FeelingItem(id: 'moved', emoji: '🥺', label: 'Moved'),
  FeelingItem(id: 'reflective', emoji: '🌿', label: 'Reflective'),
  FeelingItem(id: 'inspired', emoji: '✨', label: 'Inspired'),
  FeelingItem(id: 'devoted', emoji: '🕯️', label: 'Devoted'),
  FeelingItem(id: 'calm', emoji: '🌸', label: 'Calm'),
  FeelingItem(id: 'relieved', emoji: '🤍', label: 'Relieved'),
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
      barrierLabel: context.l10n.khatamFeelAfterReadBarrier,
      barrierColor: Colors.black.withValues(alpha: 0.60),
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
            sigmaX: 20.0 * curve.value,
            sigmaY: 20.0 * curve.value,
          ),
          child: FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curve),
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

  String _localizedFeelingLabel(BuildContext context, FeelingItem feeling) {
    final l10n = context.l10n;
    return switch (feeling.id) {
      'peaceful' => l10n.khatamFeelingPeaceful,
      'grateful' => l10n.khatamFeelingGrateful,
      'happy' => l10n.khatamFeelingHappy,
      'moved' => l10n.khatamFeelingMoved,
      'reflective' => l10n.khatamFeelingReflective,
      'inspired' => l10n.khatamFeelingInspired,
      'devoted' => l10n.khatamFeelingDevoted,
      'calm' => l10n.khatamFeelingCalm,
      'relieved' => l10n.khatamFeelingRelieved,
      _ => feeling.label,
    };
  }

  void _onFeelingTapped(FeelingItem feeling) {
    if (_isSubmitted) return;

    final localized = FeelingItem(
      id: feeling.id,
      emoji: feeling.emoji,
      label: _localizedFeelingLabel(context, feeling),
    );
    setState(() {
      _selectedFeeling = localized;
      _currentPage = 1;
    });
  }

  void _goToPreviousPage() {
    if (_isSubmitted) return;

    setState(() {
      _currentPage = 0;
    });
  }

  void _close() {
    if (!_isSubmitted) {
      Navigator.of(context).pop();
    }
  }

  void _submit() {
    final trimmed = _reflectionController.text.trim();
    if (_selectedFeeling == null || _isSubmitted || trimmed.isEmpty) return;

    setState(() {
      _isSubmitted = true;
    });

    final result = FeelAfterReadResult(
      feeling: _selectedFeeling!,
      reflectionText: trimmed,
    );

    Navigator.of(context).pop();
    widget.onComplete(result);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Material(
      color: Colors.transparent,
      child: Theme(
        data: QurafyTheme.dark,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
              ),
            ),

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
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 34.0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                AnimatedOpacity(
                                  opacity: _currentPage == 1 ? 1.0 : 0.0,
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: AnimatedScale(
                                    scale: _currentPage == 1 ? 1.0 : 0.88,
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: IgnorePointer(
                                      ignoring: _currentPage != 1,
                                      child: _CircleIconButton(
                                        icon: LucideIcons.arrowLeft,
                                        onTap: _goToPreviousPage,
                                      ),
                                    ),
                                  ),
                                ),
                                _CircleIconButton(
                                  icon: LucideIcons.x,
                                  onTap: _close,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space3),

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
                                        ? const Offset(0.10, 0.0)
                                        : const Offset(-0.10, 0.0),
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
                                    key: const ValueKey('step_one'),
                                  )
                                : _buildStepTwoReflection(
                                    context,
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

  Widget _buildStepOneFeelings(BuildContext context, {required Key key}) {
    final l10n = context.l10n;
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.khatamRecitationCompleted,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Color(0x99FFFFFF),
          ),
        ),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          l10n.khatamAlhamdulillah,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 26.0,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: -0.6,
            height: 1.2,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          l10n.khatamTodayTargetCompletedDesc,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            color: Color(0x99FFFFFF),
            height: 1.4,
          ),
        ),
        const SizedBox(height: QurafySpacing.space5),

        Text(
          widget.surahRangeText,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w600,
            color: Color(0xE6FFFFFF),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: QurafySpacing.space1),
        Text(
          '${widget.targetText} · ${widget.durationText}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, color: Color(0x8CFFFFFF)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        const SizedBox(height: QurafySpacing.space6),
        Text(
          l10n.khatamHowDoYouFeel,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: Color(0xB3FFFFFF),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 6.0,
            crossAxisSpacing: 6.0,
            childAspectRatio: 1.3,
          ),
          itemCount: kFeelings.length,
          itemBuilder: (context, index) {
            final feeling = kFeelings[index];
            final isSelected = _selectedFeeling?.id == feeling.id;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onFeelingTapped(feeling),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: isSelected ? 0.14 : 0.06,
                  ),
                  borderRadius: BorderRadius.circular(14.0),
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: isSelected ? 0.30 : 0.10,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(feeling.emoji, style: const TextStyle(fontSize: 21.0)),
                    const SizedBox(height: 4.0),
                    Text(
                      _localizedFeelingLabel(context, feeling),
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.72),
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

  Widget _buildStepTwoReflection(BuildContext context, {required Key key}) {
    final l10n = context.l10n;
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_selectedFeeling != null)
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _goToPreviousPage,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _selectedFeeling!.emoji,
                      style: const TextStyle(fontSize: 15.0),
                    ),
                    const SizedBox(width: 6.0),
                    Text(
                      l10n.khatamHeartFeels(
                        _localizedFeelingLabel(
                          context,
                          _selectedFeeling!,
                        ).toLowerCase(),
                      ),
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: Color(0xB3FFFFFF),
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Text(
                      l10n.khatamChange,
                      style: const TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: QurafySpacing.space4),

        Text(
          l10n.khatamReflectionNoteTitle,
          style: const TextStyle(
            fontSize: 21.0,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: -0.4,
            height: 1.25,
          ),
        ),
        const SizedBox(height: QurafySpacing.space1 + 2.0),
        Text(
          l10n.khatamReflectionNotePrompt,
          style: const TextStyle(
            fontSize: 12.5,
            color: Color(0x99FFFFFF),
            height: 1.45,
          ),
        ),
        const SizedBox(height: QurafySpacing.space4),

        TextField(
          controller: _reflectionController,
          maxLines: 4,
          minLines: 4,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(
            fontSize: 13.0,
            color: Colors.white,
            height: 1.5,
          ),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            isDense: true,
            hintText: l10n.khatamWriteHereHint,
            hintStyle: const TextStyle(
              fontSize: 13.0,
              color: Color(0x59FFFFFF),
              height: 1.5,
            ),
            counterText: '',
            contentPadding: const EdgeInsets.all(14.0),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.04),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14.0),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.32),
              ),
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),

        Row(
          children: [
            const Icon(LucideIcons.lock, size: 11.0, color: Color(0x73FFFFFF)),
            const SizedBox(width: 5.0),
            Expanded(
              child: Text(
                l10n.khatamE2eEncryptedNote,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0x73FFFFFF),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: QurafySpacing.space5),

        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _reflectionController,
          builder: (context, value, child) {
            return QfButton(
              onPressed: value.text.trim().isEmpty ? null : _submit,
              variant: QfButtonVariant.light,
              size: QfButtonSize.lg,
              expand: true,
              label: l10n.khatamSaveAndFinishCta,
            );
          },
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 32.0,
        height: 32.0,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(
            icon,
            size: 17.0,
            color: Colors.white.withValues(alpha: 0.70),
          ),
        ),
      ),
    );
  }
}
