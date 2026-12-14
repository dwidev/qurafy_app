import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

/// Perkenalan profil: target bacaan harian lalu panduan ibadah, tampil sekali
/// setelah login dan sebelum halaman promo Pro.
///
/// Sementara ini UI saja: pilihan hidup di state lokal dan tidak dikirim ke
/// mana pun. Penyambungan ke `PATCH /api/v1/settings` menyusul, dan sampai itu
/// terjadi overlay ini muncul kembali setiap habis login supaya mudah ditinjau.
///
/// Bentuknya sengaja tipografi dan ruang, bukan kartu: aturan overlay Qurafy
/// (`docs/design-system.md` §11.3a) melarang panel/kotak di atas blur. Seluruh
/// layar monokrom — tidak ada aksen hijau sama sekali; penanda pilihan, progres,
/// dan tombol utama memakai `ink`/putih supaya terbaca tenang di atas scrim.
class OnboardingProfileOverlay extends StatefulWidget {
  const OnboardingProfileOverlay({super.key});

  /// Menampilkan overlay non-dismissible di atas layar yang sedang aktif.
  static Future<void> show(BuildContext context) {
    return QfBlurOverlay.show<void>(
      context,
      semanticsLabel: context.l10n.onboardingProfileSemanticsLabel,
      // Layar login selalu gelap; tema dipaksa supaya teks tetap terbaca di
      // atas scrim apa pun tema aplikasi saat itu.
      child: Theme(
        data: QurafyTheme.dark,
        child: const OnboardingProfileOverlay(),
      ),
    );
  }

  @override
  State<OnboardingProfileOverlay> createState() =>
      _OnboardingProfileOverlayState();
}

class _OnboardingProfileOverlayState extends State<OnboardingProfileOverlay> {
  static const double _maxContentWidth = 400.0;

  /// 0 = target harian, 1 = panduan ibadah.
  int _step = 0;

  /// 20 menit adalah angka yang dipakai aplikasi hari ini, jadi pilihan awal
  /// tidak mengubah apa pun bila user langsung menekan Lanjut.
  int _targetMinutes = 20;

  /// `null` berarti belum dijawab — keadaan yang sah, bukan kesalahan.
  String? _gender;

  bool get _isLastStep => _step == 1;

  void _finish() => Navigator.of(context).pop();

  void _advance() {
    if (!_isLastStep) {
      setState(() => _step = 1);
      return;
    }
    _finish();
  }

  void _shiftMinutes(int delta) {
    final next = (_targetMinutes + delta).clamp(
      _OnboardingProfileLimits.minMinutes,
      _OnboardingProfileLimits.maxMinutes,
    );
    if (next == _targetMinutes) return;
    setState(() => _targetMinutes = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return PopScope(
      canPop: false,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: QurafySpacing.space5,
            vertical: QurafySpacing.space8,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Trek tipis, bukan titik atau angka: kemajuannya terbaca
                  // tanpa menambah satu pun elemen yang harus dibaca.
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    child: LinearProgressIndicator(
                      value: _isLastStep ? 1 : 0.5,
                      minHeight: 2,
                      backgroundColor: colors.edge,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.ink),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  Align(
                    alignment: Alignment.centerRight,
                    child: QfButton(
                      label: l10n.onboardingProfileSkip,
                      variant: QfButtonVariant.ghost,
                      size: QfButtonSize.sm,
                      onPressed: _finish,
                    ),
                  ),
                  // Isi langkah diletakkan lebih dekat ke tombol daripada ke
                  // tepi atas: pertanyaan dan jawabannya harus terbaca sebagai
                  // satu kelompok, bukan mengambang di tengah layar.
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    child: _isLastStep
                        ? _GenderStep(
                            key: const ValueKey('gender'),
                            selected: _gender,
                            onSelected: (value) =>
                                setState(() => _gender = value),
                          )
                        : _TargetStep(
                            key: const ValueKey('target'),
                            minutes: _targetMinutes,
                            onShift: _shiftMinutes,
                          ),
                  ),
                  const Spacer(),
                  Divider(height: 1, thickness: 1, color: colors.edge),
                  const SizedBox(height: QurafySpacing.space5),
                  QfButton(
                    label: _isLastStep
                        ? l10n.onboardingProfileStart
                        : l10n.onboardingProfileNext,
                    variant: QfButtonVariant.light,
                    size: QfButtonSize.lg,
                    expand: true,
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

/// Judul + satu baris penjelasan. Dipakai kedua langkah supaya ritmenya sama.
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
        Text(
          title,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: QurafySpacing.space2),
        Text(
          body,
          style: typography.body.copyWith(color: colors.muted, height: 1.45),
        ),
      ],
    );
  }
}

/// Langkah 1: satu angka besar yang bisa digeser, bukan deret preset. Nilainya
/// memang ingin bebas diatur, dan stepper menjaga layar tetap tenang.
class _TargetStep extends StatelessWidget {
  final int minutes;
  final ValueChanged<int> onShift;

  const _TargetStep({super.key, required this.minutes, required this.onShift});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
              onPressed: minutes > _OnboardingProfileLimits.minMinutes
                  ? () => onShift(-_OnboardingProfileLimits.step)
                  : null,
            ),
            SizedBox(
              width: 148,
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.06),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      '$minutes',
                      key: ValueKey(minutes),
                      textAlign: TextAlign.center,
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 48,
                        fontWeight: FontWeight.w600,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space1),
                  Text(
                    l10n.onboardingProfileMinutesPerDay,
                    textAlign: TextAlign.center,
                    style: typography.caption.copyWith(color: colors.muted),
                  ),
                ],
              ),
            ),
            _StepperButton(
              icon: LucideIcons.plus,
              tooltip: l10n.onboardingProfileTargetIncrease,
              onPressed: minutes < _OnboardingProfileLimits.maxMinutes
                  ? () => onShift(_OnboardingProfileLimits.step)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// Batas nilai target, dipakai widget dan tombolnya. Konstanta di satu tempat
/// supaya UI tidak bisa menawarkan angka yang ditolak backend.
class _OnboardingProfileLimits {
  static const int minMinutes = 5;
  static const int maxMinutes = 240;
  static const int step = 5;
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;

    return SizedBox(
      width: 44,
      height: 44,
      child: Material(
        type: MaterialType.transparency,
        shape: CircleBorder(
          side: BorderSide(color: enabled ? colors.edge : colors.edgeSoft),
        ),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          // Kunci dari tooltip supaya test bisa menunjuk tombol yang tepat
          // tanpa bergantung pada urutan anak.
          key: ValueKey(tooltip),
          onPressed: onPressed,
          tooltip: tooltip,
          iconSize: 18,
          splashRadius: 22,
          icon: Icon(icon, color: enabled ? colors.body : colors.faint),
        ),
      ),
    );
  }
}

/// Langkah 2: tiga baris, bukan pill. Setiap baris membawa konsekuensinya
/// sendiri, karena itulah yang menentukan pilihan user.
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepHeader(
          title: l10n.onboardingProfileGenderTitle,
          body: l10n.onboardingProfileGenderBody,
        ),
        const SizedBox(height: QurafySpacing.space4),
        // `null` adalah pilihan "lebih suka tidak menjawab", jadi tiap baris
        // membawa nilainya sendiri dan tidak ada baris yang dianggap kosong.
        _GenderRow(
          label: l10n.onboardingProfileGenderMale,
          note: l10n.onboardingProfileGenderMaleNote,
          isSelected: selected == 'male',
          showDivider: false,
          onTap: () => onSelected('male'),
        ),
        _GenderRow(
          label: l10n.onboardingProfileGenderFemale,
          note: l10n.onboardingProfileGenderFemaleNote,
          isSelected: selected == 'female',
          showDivider: true,
          onTap: () => onSelected('female'),
        ),
        _GenderRow(
          label: l10n.onboardingProfileGenderUndisclosed,
          note: l10n.onboardingProfileGenderUndisclosedNote,
          isSelected: selected == null,
          showDivider: true,
          onTap: () => onSelected(null),
        ),
      ],
    );
  }
}

class _GenderRow extends StatelessWidget {
  final String label;
  final String note;
  final bool isSelected;

  /// Garis hanya di antara baris, tidak di atas baris pertama atau di bawah
  /// baris terakhir — supaya deretannya tidak terbaca sebagai tabel.
  final bool showDivider;
  final VoidCallback onTap;

  const _GenderRow({
    required this.label,
    required this.note,
    required this.isSelected,
    required this.showDivider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
          decoration: showDivider
              ? BoxDecoration(
                  border: Border(top: BorderSide(color: colors.edge)),
                )
              : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 15,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space1),
                    Text(
                      note,
                      style: typography.caption.copyWith(color: colors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space4),
              Padding(
                padding: const EdgeInsets.only(top: QurafySpacing.space1),
                child: _SelectionRing(isSelected: isSelected),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Penanda pilihan: lingkaran kosong atau lingkaran berisi. Bukan kotak centang
/// — deretannya pilihan tunggal, dan centang di kotak terbaca seperti daftar
/// tugas.
class _SelectionRing extends StatelessWidget {
  final bool isSelected;

  const _SelectionRing({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? colors.ink : colors.edge,
          width: isSelected ? 2 : 1.5,
        ),
      ),
      child: isSelected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.ink,
                ),
              ),
            )
          : null,
    );
  }
}
