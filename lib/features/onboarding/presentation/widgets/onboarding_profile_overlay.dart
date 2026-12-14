import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

/// Batas angka pada langkah target dan langkah haid. Dikumpulkan di satu tempat
/// supaya UI tidak bisa menawarkan nilai yang nanti ditolak backend.
class _ProfileLimits {
  static const int minMinutes = 5;
  static const int maxMinutes = 240;
  static const int minuteStep = 5;

  static const int minHaidDays = 3;
  static const int maxHaidDays = 10;
  static const int minCycleDays = 21;
  static const int maxCycleDays = 40;
}

/// Perkenalan profil: target bacaan, jenis kelamin, lalu — hanya untuk
/// perempuan — setup haid. Tampil sekali setelah login, sebelum promo Pro.
///
/// Sementara ini UI saja: pilihan hidup di state lokal dan tidak dikirim ke
/// mana pun. Penyambungan ke `PATCH /api/v1/settings` menyusul, dan sampai itu
/// terjadi overlay ini muncul kembali setiap habis login supaya mudah ditinjau.
///
/// Bentuknya tipografi dan ruang, bukan kartu: aturan overlay Qurafy
/// (`docs/design-system.md` §11.3a) melarang panel/kotak di atas blur. Seluruh
/// layar monokrom — penanda pilihan, progres, dan tombol utama memakai
/// `ink`/putih supaya terbaca tenang di atas scrim.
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

/// Urutan langkah. Dibuat sebagai daftar karena langkah haid hanya ada bagi
/// perempuan, sehingga jumlah dan indeks langkah tidak tetap.
enum _Step { target, gender, haid }

class _OnboardingProfileOverlayState extends State<OnboardingProfileOverlay> {
  static const double _maxContentWidth = 400.0;

  int _stepIndex = 0;

  /// 20 menit adalah angka yang dipakai aplikasi hari ini, jadi pilihan awal
  /// tidak mengubah apa pun bila user langsung menekan Lanjut.
  int _targetMinutes = 20;

  /// `null` berarti belum dijawab — keadaan yang sah, bukan kesalahan.
  String? _gender;

  int _haidDays = 6;
  int _cycleDays = 28;

  /// Tanggal mulai haid terakhir. Diisi perkiraan dua minggu lalu supaya
  /// prediksi siklus berikutnya masuk akal tanpa memaksa user menghitung.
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
    setState(() => _stepIndex++);
  }

  void _back() {
    if (!_canGoBack) return;
    setState(() => _stepIndex--);
  }

  void _selectGender(String? value) {
    setState(() {
      _gender = value;
      // Berpindah dari perempuan ke pilihan lain bisa memendekkan daftar
      // langkah; indeks tidak boleh menunjuk langkah yang sudah tidak ada.
      _stepIndex = _stepIndex.clamp(0, _steps.length - 1);
    });
  }

  void _shiftTarget(int delta) => setState(() {
    _targetMinutes = _shift(
      _targetMinutes,
      delta,
      _ProfileLimits.minMinutes,
      _ProfileLimits.maxMinutes,
      _ProfileLimits.minuteStep,
    );
  });

  void _shiftHaid(int delta) => setState(() {
    _haidDays = _shift(
      _haidDays,
      delta,
      _ProfileLimits.minHaidDays,
      _ProfileLimits.maxHaidDays,
      1,
    );
  });

  void _shiftCycle(int delta) => setState(() {
    _cycleDays = _shift(
      _cycleDays,
      delta,
      _ProfileLimits.minCycleDays,
      _ProfileLimits.maxCycleDays,
      1,
    );
  });

  /// Menggeser nilai dalam rentang. Mengembalikan nilai lama bila hasilnya
  /// keluar batas, sehingga tombol di batas boleh tetap memanggil ini.
  int _shift(int value, int delta, int min, int max, int step) =>
      (value + delta * step).clamp(min, max);

  Future<void> _pickLastStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastStart,
      firstDate: DateTime.now().subtract(const Duration(days: 400)),
      lastDate: DateTime.now(),
      helpText: context.l10n.onboardingProfileHaidLastStart,
    );
    if (picked == null || !mounted) return;
    setState(() => _lastStart = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final step = _currentStep;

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
                      value: (_stepIndex + 1) / _steps.length,
                      minHeight: 2,
                      backgroundColor: colors.edge,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.ink),
                    ),
                  ),
                  Row(
                    children: [
                      // Tombol kembali hanya muncul saat memang ada langkah
                      // sebelumnya; di langkah pertama ia akan menyesatkan.
                      if (_canGoBack)
                        _IconTextButton(
                          icon: LucideIcons.chevronLeft,
                          label: l10n.onboardingProfileBack,
                          onPressed: _back,
                        ),
                      const Spacer(),
                      _IconTextButton(
                        label: l10n.onboardingProfileSkip,
                        onPressed: _finish,
                      ),
                    ],
                  ),
                  // Isi langkah diletakkan di antara kepala dan tombol, dan
                  // boleh digulir: di layar pendek (mis. 320×568 atau teks
                  // diperbesar) tiga baris siklus tidak muat sekaligus.
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 180),
                              child: switch (step) {
                                _Step.target => _TargetStep(
                                  key: const ValueKey('target'),
                                  minutes: _targetMinutes,
                                  onShift: _shiftTarget,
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

/// Tombol teks kecil untuk kepala overlay: kembali dan lewati.
class _IconTextButton extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback onPressed;

  const _IconTextButton({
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
        minimumSize: const Size(44, 44),
        foregroundColor: colors.muted,
        // Tanpa ini tombol memakai gaya teks Material bawaan, yang tidak
        // memakai keluarga huruf Inter seperti teks lain di layar ini.
        textStyle: typography.caption.copyWith(
          color: colors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: colors.muted),
            const SizedBox(width: QurafySpacing.space1),
          ],
          Text(
            label,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul + satu baris penjelasan. Dipakai semua langkah supaya ritmenya sama.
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
              onPressed: minutes > _ProfileLimits.minMinutes
                  ? () => onShift(-1)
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
              onPressed: minutes < _ProfileLimits.maxMinutes
                  ? () => onShift(1)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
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
        _ChoiceRow(
          label: l10n.onboardingProfileGenderMale,
          note: l10n.onboardingProfileGenderMaleNote,
          isSelected: selected == 'male',
          showDivider: false,
          onTap: () => onSelected('male'),
        ),
        _ChoiceRow(
          label: l10n.onboardingProfileGenderFemale,
          note: l10n.onboardingProfileGenderFemaleNote,
          isSelected: selected == 'female',
          showDivider: true,
          onTap: () => onSelected('female'),
        ),
        _ChoiceRow(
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

class _ChoiceRow extends StatelessWidget {
  final String label;
  final String note;
  final bool isSelected;

  /// Garis hanya di antara baris, tidak di atas baris pertama atau di bawah
  /// baris terakhir — supaya deretannya tidak terbaca sebagai tabel.
  final bool showDivider;
  final VoidCallback onTap;

  const _ChoiceRow({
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

/// Langkah 3: data siklus untuk menjeda rencana khatam secara otomatis.
///
/// Hanya tiga angka, bukan kalender penuh: yang dibutuhkan agar prediksi dan
/// jeda otomatis bekerja adalah panjang siklus, lama haid, dan kapan terakhir
/// mulai. Riwayat siklus menyusul di halaman tracker, bukan di onboarding.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepHeader(
          title: l10n.onboardingProfileHaidTitle,
          body: l10n.onboardingProfileHaidBody,
        ),
        const SizedBox(height: QurafySpacing.space5),
        _ValueRow(
          label: l10n.onboardingProfileHaidLength,
          value: l10n.onboardingProfileDays(haidDays),
          decreaseTooltip: l10n.onboardingProfileHaidLengthDecrease,
          increaseTooltip: l10n.onboardingProfileHaidLengthIncrease,
          onDecrease: haidDays > _ProfileLimits.minHaidDays
              ? () => onHaidShift(-1)
              : null,
          onIncrease: haidDays < _ProfileLimits.maxHaidDays
              ? () => onHaidShift(1)
              : null,
        ),
        _ValueRow(
          label: l10n.onboardingProfileCycleLength,
          value: l10n.onboardingProfileDays(cycleDays),
          decreaseTooltip: l10n.onboardingProfileCycleDecrease,
          increaseTooltip: l10n.onboardingProfileCycleIncrease,
          showDivider: true,
          onDecrease: cycleDays > _ProfileLimits.minCycleDays
              ? () => onCycleShift(-1)
              : null,
          onIncrease: cycleDays < _ProfileLimits.maxCycleDays
              ? () => onCycleShift(1)
              : null,
        ),
        _ValueRow(
          label: l10n.onboardingProfileHaidLastStart,
          value: l10n.onboardingProfileDateFormat(
            lastStart.day,
            lastStart.month,
            lastStart.year,
          ),
          showDivider: true,
          onTap: onPickLastStart,
        ),
        const SizedBox(height: QurafySpacing.space5),
        Text(
          l10n.onboardingProfileHaidNote,
          style: typography.caption.copyWith(color: colors.muted, height: 1.5),
        ),
      ],
    );
  }
}

/// Baris nilai: label di kiri, nilai dan tombol −/+ di kanan. Dipakai langkah
/// haid supaya tiga angka muat tanpa membuat layar penuh kontrol.
class _ValueRow extends StatelessWidget {
  final String label;
  final String value;
  final bool showDivider;
  final String? decreaseTooltip;
  final String? increaseTooltip;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  /// Bila diisi, baris menjadi tombol (dipakai untuk memilih tanggal).
  final VoidCallback? onTap;

  const _ValueRow({
    required this.label,
    required this.value,
    this.showDivider = false,
    this.decreaseTooltip,
    this.increaseTooltip,
    this.onDecrease,
    this.onIncrease,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final content = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space2),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(top: BorderSide(color: colors.edge)),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: typography.body.copyWith(color: colors.body, fontSize: 15),
            ),
          ),
          Text(
            value,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: QurafySpacing.space1),
            Icon(LucideIcons.chevronRight, size: 16, color: colors.faint),
          ],
          if (decreaseTooltip != null && increaseTooltip != null) ...[
            const SizedBox(width: QurafySpacing.space3),
            _StepperButton(
              icon: LucideIcons.minus,
              tooltip: decreaseTooltip!,
              onPressed: onDecrease,
            ),
            const SizedBox(width: QurafySpacing.space1),
            _StepperButton(
              icon: LucideIcons.plus,
              tooltip: increaseTooltip!,
              onPressed: onIncrease,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;

    return InkWell(onTap: onTap, child: content);
  }
}
