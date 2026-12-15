import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

/// Batas nilai numerik pada langkah target bacaan dan langkah siklus haid agar
/// masukan pengguna tetap berada dalam rentang yang diterima backend.
class _ProfileLimits {
  static const int minMinutes = 5;
  static const int maxMinutes = 240;
  static const int minuteStep = 5;
  static const List<int> quickTargetPresets = [10, 15, 20, 30, 45];

  static const int minHaidDays = 3;
  static const int maxHaidDays = 10;
  static const int minCycleDays = 21;
  static const int maxCycleDays = 40;
}

/// Aksen warna semantik selektif untuk opsi perempuan dan langkah siklus haid,
/// diselaraskan dengan palet Haid Tracker tanpa mengimpor widget lintas fitur.
class _CycleAccentPalette {
  final Color fill;
  final Color accent;
  final Color ink;
  final Color soft;

  const _CycleAccentPalette({
    required this.fill,
    required this.accent,
    required this.ink,
    required this.soft,
  });

  static final _CycleAccentPalette light = _CycleAccentPalette(
    fill: const Color(0xFFC82E4B),
    accent: const Color(0xFFD94A66),
    ink: const Color(0xFF9F1D38),
    soft: Color.alphaBlend(
      const Color(0xFFC82E4B).withValues(alpha: 0.10),
      const Color(0xFFFFFFFF),
    ),
  );

  static final _CycleAccentPalette dark = _CycleAccentPalette(
    fill: const Color(0xFFC83350),
    accent: const Color(0xFFF2748B),
    ink: const Color(0xFFF9B4C2),
    soft: Color.alphaBlend(
      const Color(0xFFF2748B).withValues(alpha: 0.18),
      const Color(0xFF171717),
    ),
  );

  /// Mengembalikan aksen siklus sesuai brightness tema aktif.
  static _CycleAccentPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}

/// Membentuk gradasi horizontal kiri ke kanan (sisi kiri tegas, sisi kanan
/// memudar lembut) dengan tepat dua warna agar interpolasi [AnimatedContainer]
/// selalu mulus tanpa kedip.
LinearGradient _leftToRightFadeGradient({
  required Color leftColor,
  required Color rightColor,
}) {
  return LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [leftColor, rightColor],
  );
}

/// Gradasi hijau Qurafy kiri ke kanan (pekat di kiri, memudar ke kanan) untuk
/// pilihan preset durasi dan kartu gender laki-laki saat aktif.
LinearGradient _activeGreenGradient(BuildContext context) {
  final colors = context.colors;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return _leftToRightFadeGradient(
    leftColor: Color.alphaBlend(
      colors.accent.withValues(alpha: isDark ? 0.28 : 0.22),
      colors.surface,
    ),
    rightColor: Color.alphaBlend(
      colors.accent.withValues(alpha: isDark ? 0.04 : 0.03),
      colors.surface,
    ).withValues(alpha: isDark ? 0.62 : 0.72),
  );
}

/// Gradasi merah-rose elegan kiri ke kanan (pekat di kiri, memudar ke kanan)
/// untuk kartu gender perempuan saat aktif.
LinearGradient _activeRoseGradient(
  BuildContext context,
  _CycleAccentPalette cyclePalette,
) {
  final colors = context.colors;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final baseTone = isDark ? cyclePalette.accent : cyclePalette.fill;

  return _leftToRightFadeGradient(
    leftColor: Color.alphaBlend(
      baseTone.withValues(alpha: isDark ? 0.28 : 0.20),
      colors.surface,
    ),
    rightColor: Color.alphaBlend(
      baseTone.withValues(alpha: isDark ? 0.04 : 0.03),
      colors.surface,
    ).withValues(alpha: isDark ? 0.62 : 0.72),
  );
}

/// Gradasi netral kiri ke kanan (permukaan tegas di kiri, memudar halus ke
/// kanan) dengan tint aksen opsional yang sangat lembut untuk keadaan nonaktif.
LinearGradient _inactiveLeftFadeGradient(
  BuildContext context, {
  Color? tintColor,
}) {
  final colors = context.colors;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final leftSurface = tintColor == null
      ? colors.surface
      : Color.alphaBlend(
          tintColor.withValues(alpha: isDark ? 0.08 : 0.06),
          colors.surface,
        );

  return _leftToRightFadeGradient(
    leftColor: leftSurface.withValues(alpha: isDark ? 0.90 : 0.96),
    rightColor: colors.surface.withValues(alpha: isDark ? 0.36 : 0.44),
  );
}

/// Overlay perkenalan profil setelah login: target bacaan harian, jenis
/// kelamin, dan setup siklus haid khusus bagi perempuan.
///
/// Menggunakan tirai blur adaptif (terang di light mode, gelap di dark mode)
/// tanpa kotak modal penuh sehingga layar di baliknya tetap hadir secara halus.
/// Pilihan masih hidup di state lokal sampai disambungkan ke endpoint settings.
class OnboardingProfileOverlay extends StatefulWidget {
  const OnboardingProfileOverlay({super.key});

  static const double _backdropBlurSigma = 18.0;
  static const double _lightScrimAlpha = 0.88;
  static const double _darkScrimAlpha = 0.84;

  /// Menampilkan overlay non-dismissible dengan latar blur adaptif mengikuti
  /// tema aplikasi yang sedang aktif.
  static Future<void> show(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final semanticsLabel = context.l10n.onboardingProfileSemanticsLabel;

    return showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierLabel: semanticsLabel,
      barrierColor: Colors.transparent,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => Material(
        type: MaterialType.transparency,
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          label: semanticsLabel,
          child: const OnboardingProfileOverlay(),
        ),
      ),
      transitionBuilder: (dialogContext, animation, _, dialogChild) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        final baseColor = dialogContext.colors.paper;
        final targetAlpha = isDark ? _darkScrimAlpha : _lightScrimAlpha;

        if (MediaQuery.disableAnimationsOf(dialogContext)) {
          return BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: _backdropBlurSigma,
              sigmaY: _backdropBlurSigma,
            ),
            child: ColoredBox(
              color: baseColor.withValues(alpha: targetAlpha),
              child: dialogChild,
            ),
          );
        }

        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final slide = Tween<Offset>(
          begin: const Offset(0.0, 0.02),
          end: Offset.zero,
        ).animate(curve);

        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: _backdropBlurSigma * curve.value,
            sigmaY: _backdropBlurSigma * curve.value,
          ),
          child: ColoredBox(
            color: baseColor.withValues(alpha: targetAlpha * curve.value),
            child: FadeTransition(
              opacity: curve,
              child: SlideTransition(position: slide, child: dialogChild),
            ),
          ),
        );
      },
    );
  }

  @override
  State<OnboardingProfileOverlay> createState() =>
      _OnboardingProfileOverlayState();
}

/// Urutan langkah profil. Jumlah langkah bersifat dinamis karena langkah haid
/// hanya tampil saat pengguna memilih perempuan.
enum _Step { target, gender, haid }

class _OnboardingProfileOverlayState extends State<OnboardingProfileOverlay> {
  static const double _maxContentWidth = 420.0;

  int _stepIndex = 0;
  int _transitionDirection = 1;

  /// Nilai bawaan 20 menit menyamai target default aplikasi saat ini.
  int _targetMinutes = 20;

  /// `null` menandakan pengguna memilih untuk tidak menjawab jenis kelamin.
  String? _gender;

  int _haidDays = 6;
  int _cycleDays = 28;

  /// Perkiraan awal haid terakhir diisi 14 hari sebelumnya agar pengguna tidak
  /// perlu menghitung dari nol saat pertama kali mengatur siklus.
  late DateTime _lastStart = DateTime.now().subtract(const Duration(days: 14));

  List<_Step> get _steps => [
    _Step.target,
    _Step.gender,
    if (_gender == 'female') _Step.haid,
  ];

  _Step get _currentStep => _steps[_stepIndex.clamp(0, _steps.length - 1)];

  bool get _isLastStep => _stepIndex >= _steps.length - 1;

  bool get _canGoBack => _stepIndex > 0;

  void _finish() => Navigator.of(context).pop();

  void _advance() {
    if (_isLastStep) {
      _finish();
      return;
    }
    setState(() {
      _transitionDirection = 1;
      _stepIndex++;
    });
  }

  void _back() {
    if (!_canGoBack) return;
    setState(() {
      _transitionDirection = -1;
      _stepIndex--;
    });
  }

  /// Memperbarui jenis kelamin terpilih dan menjaga indeks langkah tetap valid
  /// jika daftar langkah memendek.
  void _selectGender(String? value) {
    setState(() {
      _gender = value;
      _stepIndex = _stepIndex.clamp(0, _steps.length - 1);
    });
  }

  void _setTargetMinutes(int minutes) {
    setState(() {
      _targetMinutes = minutes.clamp(
        _ProfileLimits.minMinutes,
        _ProfileLimits.maxMinutes,
      );
    });
  }

  void _shiftTarget(int delta) {
    setState(() {
      _targetMinutes = _shift(
        _targetMinutes,
        delta,
        _ProfileLimits.minMinutes,
        _ProfileLimits.maxMinutes,
        _ProfileLimits.minuteStep,
      );
    });
  }

  void _shiftHaid(int delta) {
    setState(() {
      _haidDays = _shift(
        _haidDays,
        delta,
        _ProfileLimits.minHaidDays,
        _ProfileLimits.maxHaidDays,
        1,
      );
    });
  }

  void _shiftCycle(int delta) {
    setState(() {
      _cycleDays = _shift(
        _cycleDays,
        delta,
        _ProfileLimits.minCycleDays,
        _ProfileLimits.maxCycleDays,
        1,
      );
    });
  }

  int _shift(int value, int delta, int min, int max, int step) =>
      (value + delta * step).clamp(min, max);

  /// Membuka pemilih tanggal mulai haid terakhir dengan aksen warna siklus.
  Future<void> _pickLastStart() async {
    final cycleAccent = _CycleAccentPalette.of(context).fill;
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastStart,
      firstDate: DateTime.now().subtract(const Duration(days: 400)),
      lastDate: DateTime.now(),
      helpText: context.l10n.onboardingProfileHaidLastStart,
      builder: (pickerContext, child) {
        final theme = Theme.of(pickerContext);
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: cycleAccent,
              onPrimary: Colors.white,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _lastStart = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final step = _currentStep;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: false,
      child: SafeArea(
        child: AnimatedPadding(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space4,
            QurafySpacing.space5,
            QurafySpacing.space6 + keyboardInset,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SegmentedStepProgress(
                    stepCount: _steps.length,
                    currentIndex: _stepIndex,
                    semanticsLabel: l10n.onboardingProfileStepProgress(
                      _stepIndex + 1,
                      _steps.length,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (_canGoBack)
                        Flexible(
                          child: _OverlayTextAction(
                            icon: LucideIcons.chevronLeft,
                            label: l10n.onboardingProfileBack,
                            onPressed: _back,
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      const SizedBox(width: QurafySpacing.space2),
                      Flexible(
                        child: _OverlayTextAction(
                          label: l10n.onboardingProfileSkip,
                          onPressed: _finish,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          vertical: QurafySpacing.space4,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight:
                                (constraints.maxHeight - QurafySpacing.space8)
                                    .clamp(0.0, double.infinity),
                          ),
                          child: Align(
                            alignment: Alignment.center,
                            child: AnimatedSwitcher(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) {
                                if (reduceMotion) return child;
                                final beginOffset = Offset(
                                  0.045 * _transitionDirection,
                                  0.0,
                                );
                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: beginOffset,
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                );
                              },
                              child: switch (step) {
                                _Step.target => _TargetStep(
                                  key: const ValueKey('target'),
                                  minutes: _targetMinutes,
                                  onShift: _shiftTarget,
                                  onPresetSelected: _setTargetMinutes,
                                ),
                                _Step.gender => _GenderStep(
                                  key: const ValueKey('gender'),
                                  selected: _gender,
                                  onSelected: _selectGender,
                                ),
                                _Step.haid => _HaidStep(
                                  key: const ValueKey('haid'),
                                  haidDays: _haidDays,
                                  cycleDays: _cycleDays,
                                  lastStart: _lastStart,
                                  onHaidShift: _shiftHaid,
                                  onCycleShift: _shiftCycle,
                                  onPickLastStart: _pickLastStart,
                                ),
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfButton(
                    label: _isLastStep
                        ? l10n.onboardingProfileStart
                        : l10n.onboardingProfileNext,
                    variant: isDark
                        ? QfButtonVariant.light
                        : QfButtonVariant.dark,
                    size: QfButtonSize.lg,
                    expand: true,
                    pill: true,
                    onPressed: _advance,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Indikator progres bersegmen monokrom (hitam pekat di light mode, ink terang
/// di dark mode) yang hanya menginterpolasi warna solid tanpa perpindahan
/// `color`/`gradient` sehingga bebas flickering saat berpindah langkah.
class _SegmentedStepProgress extends StatelessWidget {
  final int stepCount;
  final int currentIndex;
  final String semanticsLabel;

  const _SegmentedStepProgress({
    required this.stepCount,
    required this.currentIndex,
    required this.semanticsLabel,
  });

  static const Color _lightActiveColor = Color(0xFF111111);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final filledColor = isDark ? colors.ink : _lightActiveColor;
    final inactiveColor = colors.edge;

    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Row(
          children: List.generate(stepCount, (index) {
            final isReached = index <= currentIndex;

            return Expanded(
              key: ValueKey('step_segment_$index'),
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0.0 : QurafySpacing.space2,
                ),
                child: AnimatedContainer(
                  key: ValueKey('step_segment_bar_$index'),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  height: 3.0,
                  decoration: BoxDecoration(
                    color: isReached ? filledColor : inactiveColor,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Tombol navigasi teks halus pada kepala overlay untuk aksi kembali dan
/// lewati dengan area sentuh minimal 44dp.
class _OverlayTextAction extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback onPressed;

  const _OverlayTextAction({
    this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space2,
          vertical: QurafySpacing.space2,
        ),
        minimumSize: const Size(44.0, 44.0),
        foregroundColor: colors.muted,
        shape: const StadiumBorder(),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16.0, color: colors.muted),
            const SizedBox(width: QurafySpacing.space1),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.label.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul editorial rata kiri dan deskripsi ringkas yang menjaga ritme konsisten
/// di seluruh langkah overlay.
class _StepHeader extends StatelessWidget {
  final String title;
  final String body;

  const _StepHeader({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 26.0,
              fontWeight: FontWeight.w600,
              height: 1.18,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          body,
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 14.5,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

/// Langkah pertama: angka target bacaan sebagai titik fokal dengan stepper
/// melingkar halus dan preset durasi bergradasi hijau kiri ke kanan.
class _TargetStep extends StatelessWidget {
  final int minutes;
  final ValueChanged<int> onShift;
  final ValueChanged<int> onPresetSelected;

  const _TargetStep({
    super.key,
    required this.minutes,
    required this.onShift,
    required this.onPresetSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepHeader(
          title: l10n.onboardingProfileTargetTitle,
          body: l10n.onboardingProfileTargetBody,
        ),
        const SizedBox(height: QurafySpacing.space8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StepperButton(
              icon: LucideIcons.minus,
              tooltip: l10n.onboardingProfileTargetDecrease,
              size: 48.0,
              onPressed: minutes > _ProfileLimits.minMinutes
                  ? () => onShift(-1)
                  : null,
            ),
            const SizedBox(width: QurafySpacing.space4),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.0, 0.08),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: FittedBox(
                      key: ValueKey(minutes),
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$minutes',
                        textAlign: TextAlign.center,
                        style: typography.heading.copyWith(
                          color: colors.ink,
                          fontSize: 56.0,
                          fontWeight: FontWeight.w600,
                          height: 1.05,
                          letterSpacing: -2.0,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space1),
                  Text(
                    l10n.onboardingProfileMinutesPerDay,
                    textAlign: TextAlign.center,
                    style: typography.label.copyWith(
                      color: colors.muted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  Container(
                    width: 28.0,
                    height: 3.0,
                    decoration: BoxDecoration(
                      gradient: _leftToRightFadeGradient(
                        leftColor: colors.accent,
                        rightColor: colors.accent.withValues(alpha: 0.25),
                      ),
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusPill,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space4),
            _StepperButton(
              icon: LucideIcons.plus,
              tooltip: l10n.onboardingProfileTargetIncrease,
              size: 48.0,
              onPressed: minutes < _ProfileLimits.maxMinutes
                  ? () => onShift(1)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: QurafySpacing.space2,
          runSpacing: QurafySpacing.space2,
          children: _ProfileLimits.quickTargetPresets.map((preset) {
            return _PresetPill(
              presetMinutes: preset,
              label: l10n.onboardingProfileMinuteShort(preset),
              isSelected: minutes == preset,
              onTap: () => onPresetSelected(preset),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Pil preset durasi bacaan dengan gradasi kiri ke kanan (sisi kiri tegas,
/// sisi kanan memudar lembut) di keadaan terpilih maupun tidak terpilih agar
/// perpindahan visual mulus tanpa kedip.
class _PresetPill extends StatelessWidget {
  final int presetMinutes;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PresetPill({
    required this.presetMinutes,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          child: AnimatedContainer(
            key: ValueKey('target_preset_$presetMinutes'),
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 44.0),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space2,
            ),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? _activeGreenGradient(context)
                  : _inactiveLeftFadeGradient(context),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              border: Border.all(
                color: isSelected
                    ? colors.accent.withValues(alpha: isDark ? 0.38 : 0.30)
                    : colors.edgeSoft,
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? colors.accent.withValues(alpha: isDark ? 0.14 : 0.08)
                      : Colors.transparent,
                  blurRadius: 12.0,
                  offset: const Offset(0.0, 4.0),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 6.0 : 0.0,
                  height: 6.0,
                  margin: EdgeInsets.only(right: isSelected ? 6.0 : 0.0),
                  decoration: BoxDecoration(
                    color: colors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  label,
                  style: typography.label.copyWith(
                    color: isSelected ? colors.ink : colors.muted,
                    fontSize: 13.0,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol bulat stepper minimal dengan permukaan kiri ke kanan halus yang
/// mempertahankan kunci berbasis tooltip untuk aksesibilitas dan pengujian.
class _StepperButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final Color? accentSplash;

  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44.0,
    this.accentSplash,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: enabled
            ? _inactiveLeftFadeGradient(context)
            : _leftToRightFadeGradient(
                leftColor: colors.edgeSoft.withValues(
                  alpha: isDark ? 0.35 : 0.65,
                ),
                rightColor: colors.edgeSoft.withValues(
                  alpha: isDark ? 0.20 : 0.35,
                ),
              ),
        border: Border.all(
          color: enabled
              ? colors.edge.withValues(alpha: isDark ? 0.65 : 0.85)
              : colors.edgeSoft,
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          key: ValueKey(tooltip),
          onPressed: onPressed,
          tooltip: tooltip,
          splashColor: accentSplash?.withValues(alpha: 0.14),
          iconSize: 17.0,
          padding: EdgeInsets.zero,
          icon: Icon(icon, color: enabled ? colors.ink : colors.faint),
        ),
      ),
    );
  }
}

/// Gaya warna per pilihan jenis kelamin agar laki-laki memakai gradasi hijau
/// Qurafy, perempuan memakai gradasi merah-rose elegan, dan opsi netral tetap
/// tenang.
enum _GenderTone { green, rose, neutral }

/// Langkah kedua: tiga kartu pilihan jenis kelamin bergradasi kiri ke kanan
/// yang bebas flickering dengan warna aksen sesuai masing-masing pilihan.
class _GenderStep extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onSelected;

  const _GenderStep({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepHeader(
          title: l10n.onboardingProfileGenderTitle,
          body: l10n.onboardingProfileGenderBody,
        ),
        const SizedBox(height: QurafySpacing.space6),
        _GenderOptionCard(
          optionKey: 'male',
          tone: _GenderTone.green,
          icon: LucideIcons.sun,
          label: l10n.onboardingProfileGenderMale,
          note: l10n.onboardingProfileGenderMaleNote,
          isSelected: selected == 'male',
          onTap: () => onSelected('male'),
        ),
        const SizedBox(height: QurafySpacing.space3),
        _GenderOptionCard(
          optionKey: 'female',
          tone: _GenderTone.rose,
          icon: LucideIcons.calendarHeart,
          label: l10n.onboardingProfileGenderFemale,
          note: l10n.onboardingProfileGenderFemaleNote,
          isSelected: selected == 'female',
          onTap: () => onSelected('female'),
        ),
        const SizedBox(height: QurafySpacing.space3),
        _GenderOptionCard(
          optionKey: 'undisclosed',
          tone: _GenderTone.neutral,
          icon: LucideIcons.slidersHorizontal,
          label: l10n.onboardingProfileGenderUndisclosed,
          note: l10n.onboardingProfileGenderUndisclosedNote,
          isSelected: selected == null,
          onTap: () => onSelected(null),
        ),
      ],
    );
  }
}

/// Kartu pilihan jenis kelamin dengan struktur dekorasi dan pohon widget tetap
/// stabil di kedua state (selalu `LinearGradient` 2 warna kiri ke kanan, border
/// selalu ada, ikon selalu terpasang) sehingga transisi 100% bebas flickering.
class _GenderOptionCard extends StatelessWidget {
  final String optionKey;
  final _GenderTone tone;
  final IconData icon;
  final String label;
  final String note;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderOptionCard({
    required this.optionKey,
    required this.tone,
    required this.icon,
    required this.label,
    required this.note,
    required this.isSelected,
    required this.onTap,
  });

  LinearGradient _cardGradient(
    BuildContext context,
    _CycleAccentPalette cyclePalette,
  ) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isSelected) {
      return switch (tone) {
        _GenderTone.green => _activeGreenGradient(context),
        _GenderTone.rose => _activeRoseGradient(context, cyclePalette),
        _GenderTone.neutral => _leftToRightFadeGradient(
          leftColor: Color.alphaBlend(
            colors.ink.withValues(alpha: isDark ? 0.16 : 0.08),
            colors.surface,
          ),
          rightColor: colors.surface.withValues(alpha: isDark ? 0.60 : 0.72),
        ),
      };
    }

    final tint = switch (tone) {
      _GenderTone.green => colors.accent,
      _GenderTone.rose => isDark ? cyclePalette.accent : cyclePalette.fill,
      _GenderTone.neutral => null,
    };
    return _inactiveLeftFadeGradient(context, tintColor: tint);
  }

  LinearGradient _badgeGradient(
    BuildContext context,
    _CycleAccentPalette cyclePalette,
  ) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isSelected) {
      return switch (tone) {
        _GenderTone.green => _leftToRightFadeGradient(
          leftColor: colors.accent,
          rightColor: isDark ? colors.chart : colors.accentDeep,
        ),
        _GenderTone.rose => _leftToRightFadeGradient(
          leftColor: cyclePalette.fill,
          rightColor: cyclePalette.accent,
        ),
        _GenderTone.neutral => _leftToRightFadeGradient(
          leftColor: colors.ink,
          rightColor: colors.body,
        ),
      };
    }

    final tint = switch (tone) {
      _GenderTone.green => colors.accent,
      _GenderTone.rose => isDark ? cyclePalette.accent : cyclePalette.fill,
      _GenderTone.neutral => colors.muted,
    };
    return _leftToRightFadeGradient(
      leftColor: Color.alphaBlend(
        tint.withValues(alpha: isDark ? 0.20 : 0.14),
        colors.surface,
      ),
      rightColor: Color.alphaBlend(
        tint.withValues(alpha: isDark ? 0.06 : 0.04),
        colors.surface,
      ),
    );
  }

  Color _borderColor(BuildContext context, _CycleAccentPalette cyclePalette) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isSelected) return colors.edgeSoft;
    return switch (tone) {
      _GenderTone.green => colors.accent.withValues(
        alpha: isDark ? 0.40 : 0.30,
      ),
      _GenderTone.rose =>
        (isDark ? cyclePalette.accent : cyclePalette.fill).withValues(
          alpha: isDark ? 0.42 : 0.30,
        ),
      _GenderTone.neutral => colors.ink.withValues(alpha: isDark ? 0.30 : 0.20),
    };
  }

  Color _shadowColor(BuildContext context, _CycleAccentPalette cyclePalette) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isSelected) {
      return Colors.black.withValues(alpha: isDark ? 0.24 : 0.04);
    }
    return switch (tone) {
      _GenderTone.green => colors.accent.withValues(
        alpha: isDark ? 0.14 : 0.08,
      ),
      _GenderTone.rose => cyclePalette.fill.withValues(
        alpha: isDark ? 0.16 : 0.08,
      ),
      _GenderTone.neutral => Colors.black.withValues(
        alpha: isDark ? 0.28 : 0.06,
      ),
    };
  }

  Color _iconColor(BuildContext context, _CycleAccentPalette cyclePalette) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isSelected) {
      return switch (tone) {
        _GenderTone.green => colors.onAccent,
        _GenderTone.rose => Colors.white,
        _GenderTone.neutral => colors.paper,
      };
    }
    return switch (tone) {
      _GenderTone.green => isDark ? colors.accent : colors.accentDeep,
      _GenderTone.rose => isDark ? cyclePalette.accent : cyclePalette.fill,
      _GenderTone.neutral => colors.muted,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final cyclePalette = _CycleAccentPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 190);
    final iconColor = _iconColor(context, cyclePalette);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18.0),
          child: AnimatedContainer(
            key: ValueKey('gender_option_$optionKey'),
            duration: duration,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 74.0),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space4,
            ),
            decoration: BoxDecoration(
              gradient: _cardGradient(context, cyclePalette),
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(
                color: _borderColor(context, cyclePalette),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _shadowColor(context, cyclePalette),
                  blurRadius: 18.0,
                  offset: const Offset(0.0, 6.0),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedContainer(
                  key: ValueKey('gender_badge_$optionKey'),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: 40.0,
                  height: 40.0,
                  decoration: BoxDecoration(
                    gradient: _badgeGradient(context, cyclePalette),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Center(
                    child: TweenAnimationBuilder<Color?>(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      tween: ColorTween(end: iconColor),
                      builder: (context, animatedColor, _) => Icon(
                        icon,
                        size: 18.0,
                        color: animatedColor ?? iconColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 15.5,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          height: 1.28,
                        ),
                      ),
                      const SizedBox(height: 3.0),
                      Text(
                        note,
                        style: typography.caption.copyWith(
                          color: isSelected ? colors.body : colors.muted,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                _SelectionCheckIndicator(
                  isSelected: isSelected,
                  tone: tone,
                  cyclePalette: cyclePalette,
                  duration: duration,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Indikator centang melingkar anti-flicker yang mempertahankan struktur
/// `LinearGradient` 2 warna, border, dan ikon centang tetap terpasang di kedua
/// keadaan.
class _SelectionCheckIndicator extends StatelessWidget {
  final bool isSelected;
  final _GenderTone tone;
  final _CycleAccentPalette cyclePalette;
  final Duration duration;

  const _SelectionCheckIndicator({
    required this.isSelected,
    required this.tone,
    required this.cyclePalette,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final activeGradient = switch (tone) {
      _GenderTone.green => _leftToRightFadeGradient(
        leftColor: colors.accent,
        rightColor: isDark ? colors.chart : colors.accentDeep,
      ),
      _GenderTone.rose => _leftToRightFadeGradient(
        leftColor: cyclePalette.fill,
        rightColor: cyclePalette.accent,
      ),
      _GenderTone.neutral => _leftToRightFadeGradient(
        leftColor: colors.ink,
        rightColor: colors.body,
      ),
    };
    final inactiveGradient = _leftToRightFadeGradient(
      leftColor: Colors.transparent,
      rightColor: Colors.transparent,
    );
    final checkColor = switch (tone) {
      _GenderTone.green => colors.onAccent,
      _GenderTone.rose => Colors.white,
      _GenderTone.neutral => colors.paper,
    };

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: 22.0,
      height: 22.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isSelected ? activeGradient : inactiveGradient,
        border: Border.all(
          color: isSelected ? Colors.transparent : colors.edge,
          width: 1.5,
        ),
      ),
      child: Center(
        child: AnimatedOpacity(
          duration: duration,
          curve: Curves.easeOutCubic,
          opacity: isSelected ? 1.0 : 0.0,
          child: Icon(LucideIcons.check, size: 13.0, color: checkColor),
        ),
      ),
    );
  }
}

/// Langkah ketiga khusus perempuan: satu permukaan bersih khas Qurafy dengan
/// pembatas hairline tipis dan aksen rose selektif pada penanda tanggal serta
/// durasi haid.
class _HaidStep extends StatelessWidget {
  final int haidDays;
  final int cycleDays;
  final DateTime lastStart;
  final ValueChanged<int> onHaidShift;
  final ValueChanged<int> onCycleShift;
  final VoidCallback onPickLastStart;

  const _HaidStep({
    super.key,
    required this.haidDays,
    required this.cycleDays,
    required this.lastStart,
    required this.onHaidShift,
    required this.onCycleShift,
    required this.onPickLastStart,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cyclePalette = _CycleAccentPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepHeader(
          title: l10n.onboardingProfileHaidTitle,
          body: l10n.onboardingProfileHaidBody,
        ),
        const SizedBox(height: QurafySpacing.space6),
        Container(
          key: const ValueKey('haid_setup_surface'),
          decoration: BoxDecoration(
            color: colors.surface.withValues(alpha: isDark ? 0.84 : 0.94),
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: colors.edgeSoft, width: 1.0),
            boxShadow: qfCardShadow(context),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HaidDateRow(
                label: l10n.onboardingProfileHaidLastStart,
                value: l10n.onboardingProfileDateFormat(
                  lastStart.day,
                  lastStart.month,
                  lastStart.year,
                ),
                cyclePalette: cyclePalette,
                onTap: onPickLastStart,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space5,
                ),
                child: Container(height: 1.0, color: colors.edgeSoft),
              ),
              _HaidMetricRow(
                label: l10n.onboardingProfileHaidLength,
                value: l10n.onboardingProfileDays(haidDays),
                valueColor: cyclePalette.ink,
                dotColor: cyclePalette.accent,
                accentSplash: cyclePalette.accent,
                decreaseTooltip: l10n.onboardingProfileHaidLengthDecrease,
                increaseTooltip: l10n.onboardingProfileHaidLengthIncrease,
                onDecrease: haidDays > _ProfileLimits.minHaidDays
                    ? () => onHaidShift(-1)
                    : null,
                onIncrease: haidDays < _ProfileLimits.maxHaidDays
                    ? () => onHaidShift(1)
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space5,
                ),
                child: Container(height: 1.0, color: colors.edgeSoft),
              ),
              _HaidMetricRow(
                label: l10n.onboardingProfileCycleLength,
                value: l10n.onboardingProfileDays(cycleDays),
                valueColor: colors.ink,
                dotColor: colors.faint,
                decreaseTooltip: l10n.onboardingProfileCycleDecrease,
                increaseTooltip: l10n.onboardingProfileCycleIncrease,
                onDecrease: cycleDays > _ProfileLimits.minCycleDays
                    ? () => onCycleShift(-1)
                    : null,
                onIncrease: cycleDays < _ProfileLimits.maxCycleDays
                    ? () => onCycleShift(1)
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 6.0,
              height: 6.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cyclePalette.accent,
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Expanded(
              child: Text(
                l10n.onboardingProfileHaidNote,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Baris interaktif pemilih tanggal mulai haid terakhir di puncak permukaan
/// setup siklus dengan aksen kalender rose lembut.
class _HaidDateRow extends StatelessWidget {
  final String label;
  final String value;
  final _CycleAccentPalette cyclePalette;
  final VoidCallback onTap;

  const _HaidDateRow({
    required this.label,
    required this.value,
    required this.cyclePalette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const ValueKey('haid_last_start_row'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72.0),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space5,
                vertical: QurafySpacing.space4,
              ),
              child: Row(
                children: [
                  Container(
                    width: 38.0,
                    height: 38.0,
                    decoration: BoxDecoration(
                      color: cyclePalette.soft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.calendarDays,
                      size: 17.0,
                      color: cyclePalette.accent,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          value,
                          style: typography.body.copyWith(
                            color: colors.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space2),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 16.0,
                    color: colors.faint,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris pengatur angka siklus yang lega dan tenang dengan label serta nilai
/// bertumpuk di kiri dan tombol `−`/`+` melingkar minimal di kanan.
class _HaidMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color dotColor;
  final Color? accentSplash;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  const _HaidMetricRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.dotColor,
    this.accentSplash,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space5,
        vertical: QurafySpacing.space4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.0,
                      height: 6.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    Flexible(
                      child: Text(
                        label,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3.0),
                Text(
                  value,
                  style: typography.body.copyWith(
                    color: valueColor,
                    fontSize: 17.5,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          _StepperButton(
            icon: LucideIcons.minus,
            tooltip: decreaseTooltip,
            accentSplash: accentSplash,
            onPressed: onDecrease,
          ),
          const SizedBox(width: QurafySpacing.space2),
          _StepperButton(
            icon: LucideIcons.plus,
            tooltip: increaseTooltip,
            accentSplash: accentSplash,
            onPressed: onIncrease,
          ),
        ],
      ),
    );
  }
}
