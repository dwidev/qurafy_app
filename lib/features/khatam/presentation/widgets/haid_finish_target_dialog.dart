import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/haid_palette.dart';
import '../../../haid/domain/entities/haid_pause.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../utils/plan_formatters.dart';

/// Pilihan penyesuaian target rencana khatam saat mengakhiri haid.
enum HaidTargetAdjustment {
  /// Mempertahankan tanggal target awal; porsi bacaan harian menyesuaikan.
  keepOriginalTarget,

  /// Memundurkan tanggal target sesuai lama haid; porsi bacaan harian tetap.
  shiftTarget,
}

/// Hasil dialog selesai haid: penyesuaian target + kapan jadwal dilanjutkan.
class HaidFinishSelection extends Equatable {
  final HaidTargetAdjustment adjustment;
  final HaidResumeOn resumeOn;

  const HaidFinishSelection({
    required this.adjustment,
    required this.resumeOn,
  });

  @override
  List<Object?> get props => [adjustment, resumeOn];
}

/// Data kontekstual yang ditampilkan pada popup pilihan penyesuaian target
/// ketika pengguna menekan "Selesai haid".
class HaidFinishTargetDialogData extends Equatable {
  /// Lama haid yang baru dijalani dalam satuan hari (minimal 1).
  final int haidDays;

  /// Nama rencana khatam aktif (opsional, untuk memberi konteks).
  final String? planName;

  /// Tanggal target khatam semula (opsional).
  final DateTime? originalTargetDate;

  /// Proyeksi tanggal target bila memilih mundurkan target (opsional).
  final DateTime? shiftedTargetDate;

  const HaidFinishTargetDialogData({
    required this.haidDays,
    this.planName,
    this.originalTargetDate,
    this.shiftedTargetDate,
  });

  /// Lama haid yang aman ditampilkan (minimal 1 hari).
  int get safeHaidDays => haidDays < 1 ? 1 : haidDays;

  @override
  List<Object?> get props => [
    haidDays,
    planName,
    originalTargetDate,
    shiftedTargetDate,
  ];
}

/// Popup pilihan wajib untuk menentukan penyesuaian target khatam ketika
/// pengguna menandai selesai haid.
///
/// Tidak ada opsi yang terpilih secara default sehingga pengguna wajib memilih
/// antara "Tetap target awal" atau "Mundurkan target" sebelum tombol konfirmasi
/// aktif. Mengembalikan [HaidTargetAdjustment] yang dipilih atau `null` bila
/// pengguna membatalkan dialog.
class HaidFinishTargetDialog extends StatefulWidget {
  /// Informasi ringkas durasi haid dan proyeksi tanggal target.
  final HaidFinishTargetDialogData data;

  const HaidFinishTargetDialog({super.key, required this.data});

  /// Membuka popup pilihan target dan mengembalikan pilihan pengguna.
  static Future<HaidFinishSelection?> show(
    BuildContext context, {
    required HaidFinishTargetDialogData data,
  }) {
    return showDialog<HaidFinishSelection>(
      context: context,
      barrierDismissible: true,
      builder: (_) => HaidFinishTargetDialog(data: data),
    );
  }

  @override
  State<HaidFinishTargetDialog> createState() => _HaidFinishTargetDialogState();
}

class _HaidFinishTargetDialogState extends State<HaidFinishTargetDialog> {
  HaidTargetAdjustment? _selected;
  HaidResumeOn _resumeOn = HaidResumeOn.tomorrow;

  void _select(HaidTargetAdjustment value) {
    setState(() => _selected = value);
  }

  void _selectResumeOn(HaidResumeOn value) {
    setState(() => _resumeOn = value);
  }

  void _confirm() {
    final choice = _selected;
    if (choice == null) return;
    Navigator.of(context).pop(
      HaidFinishSelection(adjustment: choice, resumeOn: _resumeOn),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final data = widget.data;
    final originalDate = data.originalTargetDate;
    final shiftedDate = data.shiftedTargetDate;
    final planName = data.planName;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space4,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400.0),
        child: Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(24.0),
            border: Border.all(color: colors.edgeSoft, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.08),
                blurRadius: 28.0,
                offset: const Offset(0.0, 10.0),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(QurafySpacing.space5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38.0,
                      height: 38.0,
                      decoration: BoxDecoration(
                        color: palette.periodSoft,
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      child: Icon(
                        LucideIcons.droplet,
                        size: 16.0,
                        color: palette.periodAccent,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey('haid_finish_dialog_close'),
                      tooltip: l10n.haidCloseSheet,
                      constraints: const BoxConstraints(
                        minWidth: 44.0,
                        minHeight: 44.0,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Container(
                        width: 32.0,
                        height: 32.0,
                        decoration: BoxDecoration(
                          color: colors.edgeSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.x,
                          size: 15.0,
                          color: colors.ink,
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),
                Text(
                  l10n.haidFinishDialogTitle,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 19.0,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space1),
                Text(
                  l10n.haidFinishDialogBody(data.safeHaidDays),
                  style: typography.body.copyWith(
                    color: colors.muted,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
                if (planName != null && planName.trim().isNotEmpty) ...[
                  const SizedBox(height: QurafySpacing.space1),
                  Text(
                    l10n.haidFinishDialogPlanContext(planName.trim()),
                    style: typography.caption.copyWith(
                      color: colors.body,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: QurafySpacing.space4),
                _TargetOptionCard(
                  key: const ValueKey('haid_finish_option_keep'),
                  title: l10n.haidFinishOptionKeepTitle,
                  description: l10n.haidFinishOptionKeepBody,
                  isSelected:
                      _selected == HaidTargetAdjustment.keepOriginalTarget,
                  metaWidget: originalDate == null
                      ? null
                      : _OptionDateMeta(
                          text: l10n.haidFinishOptionKeepDate(
                            formatLocalizedShortDate(context, originalDate),
                          ),
                        ),
                  onTap: () => _select(HaidTargetAdjustment.keepOriginalTarget),
                ),
                const SizedBox(height: QurafySpacing.space3),
                _TargetOptionCard(
                  key: const ValueKey('haid_finish_option_shift'),
                  title: l10n.haidFinishOptionShiftTitle,
                  description: l10n.haidFinishOptionShiftBody,
                  isSelected: _selected == HaidTargetAdjustment.shiftTarget,
                  metaWidget: (originalDate != null && shiftedDate != null)
                      ? _OptionShiftDateMeta(
                          originalDate: formatLocalizedShortDate(
                            context,
                            originalDate,
                          ),
                          shiftedDate: formatLocalizedShortDate(
                            context,
                            shiftedDate,
                          ),
                          deltaLabel: l10n.haidFinishOptionShiftDays(
                            data.safeHaidDays,
                          ),
                        )
                      : null,
                  onTap: () => _select(HaidTargetAdjustment.shiftTarget),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  l10n.haidFinishResumeLabel,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _ResumeDayCard(
                          key: const ValueKey('haid_finish_resume_today'),
                          title: l10n.haidFinishResumeTodayTitle,
                          description: l10n.haidFinishResumeTodayDesc,
                          isSelected: _resumeOn == HaidResumeOn.today,
                          onTap: () => _selectResumeOn(HaidResumeOn.today),
                        ),
                      ),
                      const SizedBox(width: QurafySpacing.space3),
                      Expanded(
                        child: _ResumeDayCard(
                          key: const ValueKey('haid_finish_resume_tomorrow'),
                          title: l10n.haidFinishResumeTomorrowTitle,
                          description: l10n.haidFinishResumeTomorrowDesc,
                          isSelected: _resumeOn == HaidResumeOn.tomorrow,
                          onTap: () => _selectResumeOn(HaidResumeOn.tomorrow),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_selected == null) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  Text(
                    l10n.haidFinishSelectionHint,
                    textAlign: TextAlign.center,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: QurafySpacing.space4),
                QfButton(
                  key: const ValueKey('haid_finish_confirm_button'),
                  label: l10n.haidActionEnd,
                  variant: isDark
                      ? QfButtonVariant.light
                      : QfButtonVariant.dark,
                  size: QfButtonSize.lg,
                  expand: true,
                  onPressed: _selected == null ? null : _confirm,
                ),
                const SizedBox(height: QurafySpacing.space1),
                Center(
                  child: TextButton(
                    key: const ValueKey('haid_finish_cancel_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(88.0, 44.0),
                      foregroundColor: colors.muted,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.haidFinishCancelAction,
                      style: typography.body.copyWith(
                        color: colors.muted,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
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

/// Membentuk gradasi horizontal kanan ke kiri (sisi kanan tegas, sisi kiri
/// memudar lembut) dengan dua warna agar interpolasi [AnimatedContainer]
/// selalu mulus tanpa kedip.
LinearGradient _rightToLeftFadeGradient({
  required Color rightColor,
  required Color leftColor,
}) {
  return LinearGradient(
    begin: Alignment.centerRight,
    end: Alignment.centerLeft,
    colors: [rightColor, leftColor],
  );
}

/// Gradasi pink/rose kanan ke kiri untuk kartu opsi target yang terpilih,
/// adaptif pada mode terang dan gelap memakai token [HaidPalette].
LinearGradient _selectedOptionGradient(BuildContext context) {
  final colors = context.colors;
  final palette = HaidPalette.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return _rightToLeftFadeGradient(
    rightColor: Color.alphaBlend(
      palette.periodAccent.withValues(alpha: isDark ? 0.32 : 0.26),
      colors.surface,
    ),
    leftColor: Color.alphaBlend(
      palette.periodAccent.withValues(alpha: isDark ? 0.10 : 0.07),
      colors.surface,
    ),
  );
}

/// Permukaan pink sangat lembut tanpa border untuk kartu opsi yang belum
/// terpilih, tetap memakai `LinearGradient` dua warna kanan ke kiri agar
/// transisi [AnimatedContainer] ke keadaan terpilih berlangsung mulus.
LinearGradient _unselectedOptionGradient(BuildContext context) {
  final colors = context.colors;
  final palette = HaidPalette.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final softPink = Color.alphaBlend(
    palette.periodAccent.withValues(alpha: isDark ? 0.08 : 0.06),
    colors.surface,
  );
  return _rightToLeftFadeGradient(rightColor: softPink, leftColor: softPink);
}

/// Kartu pilihan kapan jadwal dilanjutkan (Hari ini / Besok).
class _ResumeDayCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _ResumeDayCard({
    super.key,
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(14.0);

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: isSelected
                  ? Color.alphaBlend(
                      palette.periodAccent.withValues(
                        alpha: isDark ? 0.28 : 0.20,
                      ),
                      colors.surface,
                    )
                  : Color.alphaBlend(
                      palette.periodAccent.withValues(
                        alpha: isDark ? 0.08 : 0.06,
                      ),
                      colors.surface,
                    ),
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? palette.periodAccent
                    : colors.edgeSoft,
                width: isSelected ? 1.2 : 1.0,
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isSelected
                              ? LucideIcons.checkCircle2
                              : LucideIcons.circle,
                          size: 15.0,
                          color: isSelected
                              ? palette.periodAccent
                              : colors.muted,
                        ),
                        const SizedBox(width: 6.0),
                        Expanded(
                          child: Text(
                            title,
                            style: typography.body.copyWith(
                              color: colors.ink,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      description,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu opsi pilihan tunggal tanpa border dengan gradasi kanan ke kiri saat
/// terpilih, indikator radio tegas, dan dukungan aksesibilitas `Semantics`.
class _TargetOptionCard extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final Widget? metaWidget;
  final VoidCallback onTap;

  const _TargetOptionCard({
    super.key,
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
    this.metaWidget,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final radius = BorderRadius.circular(16.0);

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: isSelected
              ? _selectedOptionGradient(context)
              : _unselectedOptionGradient(context),
          borderRadius: radius,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44.0),
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2.0),
                      child: _OptionRadioDot(
                        isSelected: isSelected,
                        duration: duration,
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: typography.body.copyWith(
                              color: colors.ink,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: QurafySpacing.space1),
                          Text(
                            description,
                            style: typography.caption.copyWith(
                              color: isSelected ? colors.body : colors.muted,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                          if (metaWidget != null) ...[
                            const SizedBox(height: QurafySpacing.space2),
                            metaWidget!,
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Penanda pilihan tunggal yang mengikuti warna rose [HaidPalette] saat
/// terpilih dan netral saat tidak terpilih.
class _OptionRadioDot extends StatelessWidget {
  final bool isSelected;
  final Duration duration;

  const _OptionRadioDot({required this.isSelected, required this.duration});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = HaidPalette.of(context);

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: 20.0,
      height: 20.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? palette.periodFill : Colors.transparent,
        border: Border.all(
          color: isSelected ? palette.periodFill : colors.muted,
          width: 1.5,
        ),
      ),
      child: isSelected
          ? Center(
              child: Container(
                width: 7.0,
                height: 7.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.periodOnRed,
                ),
              ),
            )
          : null,
    );
  }
}

/// Baris meta tanggal untuk opsi mempertahankan target awal.
class _OptionDateMeta extends StatelessWidget {
  final String text;

  const _OptionDateMeta({required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.calendar, size: 12.5, color: colors.body),
        const SizedBox(width: 6.0),
        Flexible(
          child: Text(
            text,
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Baris meta pergeseran tanggal untuk opsi memundurkan target khatam.
class _OptionShiftDateMeta extends StatelessWidget {
  final String originalDate;
  final String shiftedDate;
  final String deltaLabel;

  const _OptionShiftDateMeta({
    required this.originalDate,
    required this.shiftedDate,
    required this.deltaLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6.0,
      runSpacing: 2.0,
      children: [
        Text(
          originalDate,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.0,
            decoration: TextDecoration.lineThrough,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Icon(LucideIcons.arrowRight, size: 12.0, color: colors.muted),
        Text(
          shiftedDate,
          style: typography.caption.copyWith(
            color: colors.ink,
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          '($deltaLabel)',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
