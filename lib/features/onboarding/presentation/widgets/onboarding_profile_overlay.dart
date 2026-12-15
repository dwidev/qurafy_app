import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';
import 'package:qurafy_app/core/widgets/qf_habit_check_dot.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';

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

/// Aksen warna semantik selektif untuk langkah siklus haid, diselaraskan dengan
/// palet Haid Tracker tanpa mengimpor widget lintas fitur.
class _CycleAccentPalette {
  final Color fill;
  final Color accent;
  final Color ink;
  final Color soft;
  final Color softBorder;

  const _CycleAccentPalette({
    required this.fill,
    required this.accent,
    required this.ink,
    required this.soft,
    required this.softBorder,
  });

  static final _CycleAccentPalette light = _CycleAccentPalette(
    fill: const Color(0xFFC82E4B),
    accent: const Color(0xFFD94A66),
    ink: const Color(0xFF9F1D38),
    soft: Color.alphaBlend(
      const Color(0xFFC82E4B).withValues(alpha: 0.10),
      const Color(0xFFFFFFFF),
    ),
    softBorder: const Color(0xFFC82E4B).withValues(alpha: 0.22),
  );

  static final _CycleAccentPalette dark = _CycleAccentPalette(
    fill: const Color(0xFFC83350),
    accent: const Color(0xFFF2748B),
    ink: const Color(0xFFF9B4C2),
    soft: Color.alphaBlend(
      const Color(0xFFF2748B).withValues(alpha: 0.18),
      const Color(0xFF171717),
    ),
    softBorder: const Color(0xFFF2748B).withValues(alpha: 0.30),
  );

  /// Mengembalikan aksen siklus sesuai brightness tema aktif.
  static _CycleAccentPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }

  /// Gradasi merah-rose lembut untuk elemen aktif fase haid.
  LinearGradient get accentGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [fill, accent],
  );

  /// Gradasi permukaan rose pucat ke `surface` untuk kartu tanggal haid.
  LinearGradient surfaceGradient(BuildContext context) {
    final colors = context.colors;
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [soft, colors.surface],
    );
  }
}

/// Gradasi hijau terpilih khas Qurafy yang diturunkan dari pola
/// [QfFieldSurface.selectedGradientOf] pada Create Plan Page, disesuaikan agar
/// tetap terbaca jelas di atas tirai blur pada mode terang maupun gelap.
LinearGradient _selectedEmeraldGradient(BuildContext context) {
  final colors = context.colors;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: isDark
        ? [
            Color.alphaBlend(
              colors.accent.withValues(alpha: 0.22),
              colors.surface,
            ),
            Color.alphaBlend(
              colors.accent.withValues(alpha: 0.07),
              colors.surface,
            ),
          ]
        : [
            Color.alphaBlend(
              colors.accent.withValues(alpha: 0.14),
              colors.surface,
            ),
            Color.alphaBlend(
              colors.accent.withValues(alpha: 0.04),
              colors.surface,
            ),
          ],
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
    final cyclePalette = _CycleAccentPalette.of(context);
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
                    activeGradient: step == _Step.haid
                        ? cyclePalette.accentGradient
                        : qfProgressGradient(isDark: isDark),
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

/// Indikator progres bersegmen tipis dengan gradasi hijau Qurafy pada langkah
/// profil umum dan gradasi rose selektif pada langkah siklus haid.
class _SegmentedStepProgress extends StatelessWidget {
  final int stepCount;
  final int currentIndex;
  final LinearGradient activeGradient;
  final String semanticsLabel;

  const _SegmentedStepProgress({
    required this.stepCount,
    required this.currentIndex,
    required this.activeGradient,
    required this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Row(
          children: List.generate(stepCount, (index) {
            final isCurrent = index == currentIndex;
            final isCompleted = index < currentIndex;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 0.0 : QurafySpacing.space2,
                ),
                child: AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  height: 3.5,
                  decoration: BoxDecoration(
                    gradient: isCurrent ? activeGradient : null,
                    color: isCurrent
                        ? null
                        : isCompleted
                        ? colors.accent.withValues(alpha: 0.45)
                        : colors.edge,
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
/// permukaan gradasi lembut dan preset durasi bergaya pil hijau Qurafy seperti
/// pada Create Plan Page.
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                      gradient: qfProgressGradient(isDark: isDark),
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

/// Pil preset menit bacaan dengan bahasa visual Create Plan Page: gradasi
/// hijau halus + titik aksen saat terpilih dan permukaan gradasi netral saat
/// tidak terpilih.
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
                  ? _selectedEmeraldGradient(context)
                  : QfFieldSurface.gradientOf(context),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              border: Border.all(
                color: isSelected
                    ? colors.accent.withValues(alpha: isDark ? 0.34 : 0.26)
                    : colors.edgeSoft,
                width: 1.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: colors.accent.withValues(
                          alpha: isDark ? 0.14 : 0.08,
                        ),
                        blurRadius: 12.0,
                        offset: const Offset(0.0, 4.0),
                      ),
                    ]
                  : const [],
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
                    color: isSelected
                        ? (isDark ? colors.ink : colors.accentDeep)
                        : colors.muted,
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

/// Tombol bulat stepper dengan gradasi bahan lembut ala Create Plan Page yang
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
        gradient: enabled ? QfFieldSurface.gradientOf(context) : null,
        color: enabled
            ? null
            : colors.edgeSoft.withValues(alpha: isDark ? 0.35 : 0.65),
        border: Border.all(
          color: enabled
              ? colors.edge.withValues(alpha: isDark ? 0.55 : 0.70)
              : colors.edgeSoft,
          width: 1.0,
        ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                  blurRadius: 10.0,
                  offset: const Offset(0.0, 3.0),
                ),
              ]
            : const [],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          key: ValueKey(tooltip),
          onPressed: onPressed,
          tooltip: tooltip,
          splashColor: accentSplash?.withValues(alpha: 0.14),
          iconSize: 18.0,
          padding: EdgeInsets.zero,
          icon: Icon(icon, color: enabled ? colors.ink : colors.faint),
        ),
      ),
    );
  }
}

/// Langkah kedua: tiga kartu pilihan jenis kelamin bergaya editorial dengan
/// ikon konsekuensi fitur dan keadaan terpilih bergradasi hijau Qurafy.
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
          icon: LucideIcons.sun,
          label: l10n.onboardingProfileGenderMale,
          note: l10n.onboardingProfileGenderMaleNote,
          isSelected: selected == 'male',
          onTap: () => onSelected('male'),
        ),
        const SizedBox(height: QurafySpacing.space3),
        _GenderOptionCard(
          optionKey: 'female',
          icon: LucideIcons.calendarHeart,
          label: l10n.onboardingProfileGenderFemale,
          note: l10n.onboardingProfileGenderFemaleNote,
          isSelected: selected == 'female',
          onTap: () => onSelected('female'),
        ),
        const SizedBox(height: QurafySpacing.space3),
        _GenderOptionCard(
          optionKey: 'undisclosed',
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

/// Kartu pilihan jenis kelamin dengan medali ikon fitur, permukaan gradasi
/// hijau halus saat terpilih, dan penanda centang gradasi hijau Qurafy.
class _GenderOptionCard extends StatelessWidget {
  final String optionKey;
  final IconData icon;
  final String label;
  final String note;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderOptionCard({
    required this.optionKey,
    required this.icon,
    required this.label,
    required this.note,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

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
              gradient: isSelected
                  ? _selectedEmeraldGradient(context)
                  : QfFieldSurface.gradientOf(context),
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(
                color: isSelected
                    ? colors.accent.withValues(alpha: isDark ? 0.38 : 0.28)
                    : colors.edgeSoft,
                width: isSelected ? 1.2 : 1.0,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: colors.accent.withValues(
                          alpha: isDark ? 0.14 : 0.08,
                        ),
                        blurRadius: 18.0,
                        offset: const Offset(0.0, 6.0),
                      ),
                    ]
                  : qfCardShadow(context),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: 40.0,
                  height: 40.0,
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? qfProgressGradient(isDark: isDark)
                        : null,
                    color: isSelected ? null : colors.edgeSoft,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Icon(
                    icon,
                    size: 18.0,
                    color: isSelected ? colors.onAccent : colors.muted,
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
                _EmeraldCheckIndicator(
                  isSelected: isSelected,
                  brightness: brightness,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Indikator pilihan melingkar dengan centang gradasi hijau Qurafy saat aktif.
class _EmeraldCheckIndicator extends StatelessWidget {
  final bool isSelected;
  final Brightness brightness;

  const _EmeraldCheckIndicator({
    required this.isSelected,
    required this.brightness,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 22.0,
      height: 22.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isSelected ? qfHabitDoneGradient(brightness) : null,
        border: isSelected ? null : Border.all(color: colors.edge, width: 1.5),
      ),
      child: isSelected
          ? Icon(LucideIcons.check, size: 13.0, color: colors.onAccent)
          : null,
    );
  }
}

/// Langkah ketiga khusus perempuan: kartu tanggal mulai haid bergradasi rose
/// lembut diikuti kartu ritme siklus dengan pita proporsi langsung dan stepper
/// durasi yang lega.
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
    final cyclePalette = _CycleAccentPalette.of(context);
    final haidRatio = (haidDays / cycleDays).clamp(0.08, 0.65);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepHeader(
          title: l10n.onboardingProfileHaidTitle,
          body: l10n.onboardingProfileHaidBody,
        ),
        const SizedBox(height: QurafySpacing.space6),
        _LastStartDateCard(
          label: l10n.onboardingProfileHaidLastStart,
          value: l10n.onboardingProfileDateFormat(
            lastStart.day,
            lastStart.month,
            lastStart.year,
          ),
          cyclePalette: cyclePalette,
          onTap: onPickLastStart,
        ),
        const SizedBox(height: QurafySpacing.space4),
        Container(
          key: const ValueKey('haid_cycle_rhythm_card'),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: colors.edgeSoft, width: 1.0),
            boxShadow: qfCardShadow(context),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  QurafySpacing.space4,
                  QurafySpacing.space4,
                  QurafySpacing.space4,
                  QurafySpacing.space2,
                ),
                child: _CycleProportionRibbon(
                  ratio: haidRatio,
                  cyclePalette: cyclePalette,
                ),
              ),
              _CycleStepperRow(
                label: l10n.onboardingProfileHaidLength,
                value: l10n.onboardingProfileDays(haidDays),
                valueColor: cyclePalette.ink,
                indicatorColor: cyclePalette.accent,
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
                  horizontal: QurafySpacing.space4,
                ),
                child: Container(
                  height: 1.0,
                  color: colors.edgeSoft.withValues(alpha: 0.90),
                ),
              ),
              _CycleStepperRow(
                label: l10n.onboardingProfileCycleLength,
                value: l10n.onboardingProfileDays(cycleDays),
                valueColor: colors.ink,
                indicatorColor: colors.faint,
                decreaseTooltip: l10n.onboardingProfileCycleDecrease,
                increaseTooltip: l10n.onboardingProfileCycleIncrease,
                onDecrease: cycleDays > _ProfileLimits.minCycleDays
                    ? () => onCycleShift(-1)
                    : null,
                onIncrease: cycleDays < _ProfileLimits.maxCycleDays
                    ? () => onCycleShift(1)
                    : null,
              ),
              const SizedBox(height: QurafySpacing.space1),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space4),
        Text(
          l10n.onboardingProfileHaidNote,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

/// Kartu interaktif tanggal mulai haid terakhir dengan gradasi rose pucat ke
/// permukaan netral Qurafy dan medali kalender crimson-rose.
class _LastStartDateCard extends StatelessWidget {
  final String label;
  final String value;
  final _CycleAccentPalette cyclePalette;
  final VoidCallback onTap;

  const _LastStartDateCard({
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
          onTap: onTap,
          borderRadius: BorderRadius.circular(18.0),
          child: Container(
            key: const ValueKey('haid_last_start_card'),
            constraints: const BoxConstraints(minHeight: 72.0),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
            decoration: BoxDecoration(
              gradient: cyclePalette.surfaceGradient(context),
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(color: cyclePalette.softBorder, width: 1.0),
              boxShadow: qfCardShadow(context),
            ),
            child: Row(
              children: [
                Container(
                  width: 42.0,
                  height: 42.0,
                  decoration: BoxDecoration(
                    gradient: cyclePalette.accentGradient,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: const Icon(
                    LucideIcons.calendarDays,
                    size: 18.0,
                    color: Colors.white,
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
                          color: cyclePalette.ink,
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
                Container(
                  width: 32.0,
                  height: 32.0,
                  decoration: BoxDecoration(
                    color: cyclePalette.soft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 16.0,
                    color: cyclePalette.accent,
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

/// Pita proporsi visual fase haid terhadap total panjang siklus yang bergerak
/// halus saat durasi diubah, selaras dengan bahasa visual Haid Tracker.
class _CycleProportionRibbon extends StatelessWidget {
  final double ratio;
  final _CycleAccentPalette cyclePalette;

  const _CycleProportionRibbon({
    required this.ratio,
    required this.cyclePalette,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
        child: SizedBox(
          height: 8.0,
          child: ColoredBox(
            color: colors.edgeSoft,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                widthFactor: ratio,
                heightFactor: 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: cyclePalette.accentGradient,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris pengatur angka siklus dengan label dan nilai bertumpuk di sisi kiri
/// agar tetap lapang pada layar sempit dan skala teks besar.
class _CycleStepperRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color indicatorColor;
  final Color? accentSplash;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  const _CycleStepperRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.indicatorColor,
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
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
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
                      width: 7.0,
                      height: 7.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: indicatorColor,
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
                    fontSize: 18.0,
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
