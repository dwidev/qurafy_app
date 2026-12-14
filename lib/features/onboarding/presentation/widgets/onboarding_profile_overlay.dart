import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/chips/qf_pill.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

/// Perkenalan profil: target bacaan harian lalu gender, tampil sekali setelah
/// login dan sebelum halaman promo Pro.
///
/// Sementara ini UI saja: pilihan hidup di state lokal dan tidak dikirim ke
/// mana pun. Penyambungan ke `PATCH /api/v1/settings` menyusul, dan sampai itu
/// terjadi overlay ini muncul kembali setiap habis login supaya mudah ditinjau.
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
  static const List<int> _targetPresets = [10, 20, 30, 45];

  /// 0 = target harian, 1 = gender.
  int _step = 0;

  /// 20 menit adalah angka yang dipakai aplikasi hari ini, jadi pilihan awal
  /// tidak mengubah apa pun bila user langsung menekan Lanjut.
  int _targetMinutes = 20;

  /// `null` berarti belum dijawab — keadaan yang sah, bukan kesalahan.
  String? _gender;

  void _finish() => Navigator.of(context).pop();

  void _advance() {
    if (_step == 0) {
      setState(() => _step = 1);
      return;
    }
    _finish();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return PopScope(
      canPop: false,
      child: SafeArea(
        child: Padding(
          padding: QurafySpacing.all5,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _StepDots(active: _step, total: 2),
                      const Spacer(),
                      QfButton(
                        label: l10n.onboardingProfileSkip,
                        variant: QfButtonVariant.ghost,
                        size: QfButtonSize.sm,
                        onPressed: _finish,
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    child: _step == 0
                        ? _StepContent(
                            key: const ValueKey('target'),
                            title: l10n.onboardingProfileTargetTitle,
                            body: l10n.onboardingProfileTargetBody,
                            options: [
                              for (final minutes in _targetPresets)
                                QfPill(
                                  label: l10n.onboardingProfileMinutes(minutes),
                                  isSelected: _targetMinutes == minutes,
                                  onTap: () =>
                                      setState(() => _targetMinutes = minutes),
                                ),
                            ],
                          )
                        : _StepContent(
                            key: const ValueKey('gender'),
                            title: l10n.onboardingProfileGenderTitle,
                            body: l10n.onboardingProfileGenderBody,
                            options: [
                              QfPill(
                                label: l10n.onboardingProfileGenderMale,
                                isSelected: _gender == 'male',
                                onTap: () => setState(() => _gender = 'male'),
                              ),
                              QfPill(
                                label: l10n.onboardingProfileGenderFemale,
                                isSelected: _gender == 'female',
                                onTap: () => setState(() => _gender = 'female'),
                              ),
                              QfPill(
                                label: l10n.onboardingProfileGenderUndisclosed,
                                isSelected: _gender == null,
                                onTap: () => setState(() => _gender = null),
                              ),
                            ],
                          ),
                  ),
                  const Spacer(flex: 3),
                  QfButton(
                    label: _step == 0
                        ? l10n.onboardingProfileNext
                        : l10n.onboardingProfileStart,
                    variant: QfButtonVariant.primary,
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

/// Satu langkah: judul, penjelasan satu paragraf, lalu deretan pilihan.
class _StepContent extends StatelessWidget {
  final String title;
  final String body;
  final List<Widget> options;

  const _StepContent({
    super.key,
    required this.title,
    required this.body,
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: typography.heading.copyWith(color: colors.ink)),
        const SizedBox(height: QurafySpacing.space3),
        Text(
          body,
          style: typography.body.copyWith(color: colors.body, height: 1.5),
        ),
        const SizedBox(height: QurafySpacing.space6),
        Wrap(
          spacing: QurafySpacing.space2,
          runSpacing: QurafySpacing.space2,
          children: options,
        ),
      ],
    );
  }
}

/// Penanda posisi langkah. Titik, bukan angka: jumlah langkahnya kecil dan
/// angkanya tidak menambah informasi apa pun.
class _StepDots extends StatelessWidget {
  final int active;
  final int total;

  const _StepDots({required this.active, required this.total});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Container(
            width: i == active ? 20 : 6,
            height: 6,
            margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
            decoration: BoxDecoration(
              color: i == active ? colors.accent : colors.edge,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            ),
          ),
      ],
    );
  }
}
