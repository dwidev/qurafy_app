import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

import '../bloc/haid_cubit.dart';

const List<String> _monthShortId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _monthShortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatToday(BuildContext context, DateTime date) {
  final isIndonesian = Localizations.localeOf(context).languageCode == 'id';
  final months = isIndonesian ? _monthShortId : _monthShortEn;
  return '${date.day} ${months[date.month - 1]}';
}

/// Prompt beranda: "Hari ini mulai haid?" yang muncul saat siklus diperkirakan
/// dimulai, satu kali per siklus.
///
/// Mengikuti aturan overlay Qurafy: blur penuh tanpa kartu dan sepenuhnya
/// monokrom tanpa aksen hijau. Komposisinya memakai busur siklus tenang, satu
/// pertanyaan besar, satu kalimat singkat, dan hierarki tombol asimetris di
/// bawah agar tidak terasa seperti dialog konfirmasi bawaan.
class HaidPromptOverlay extends StatelessWidget {
  final int averageCycleDays;

  const HaidPromptOverlay({super.key, required this.averageCycleDays});

  /// Menampilkan prompt; mengembalikan `true` bila pengguna menandai mulai.
  static Future<bool> show(BuildContext context, {HaidCubit? cubit}) async {
    final resolved =
        cubit ?? (getIt.isRegistered<HaidCubit>() ? getIt<HaidCubit>() : null);
    if (resolved == null) return false;
    final answer = await QfBlurOverlay.show<bool>(
      context,
      semanticsLabel: context.l10n.haidPromptSemanticsLabel,
      child: Theme(
        data: QurafyTheme.dark,
        child: HaidPromptOverlay(
          averageCycleDays: resolved.state.averageCycleDays,
        ),
      ),
    );
    if (answer == true) {
      await resolved.startToday();
    } else {
      resolved.dismissPrompt();
    }
    return answer == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final todayLabel = _formatToday(context, DateTime.now());

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space5,
          vertical: QurafySpacing.space8,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _MonochromeCycleHorizon(inkColor: colors.ink),
                              const SizedBox(height: QurafySpacing.space5),
                              Text(
                                l10n.haidPromptMeta(
                                  todayLabel,
                                  averageCycleDays,
                                ),
                                style: typography.label.copyWith(
                                  color: colors.muted,
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space3),
                              Text(
                                l10n.haidPromptTitle,
                                style: typography.heading.copyWith(
                                  color: colors.ink,
                                  fontSize: 30.0,
                                  fontWeight: FontWeight.w600,
                                  height: 1.15,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space3),
                              Text(
                                l10n.haidPromptBody,
                                style: typography.body.copyWith(
                                  color: colors.muted,
                                  fontSize: 15.0,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Divider(
                  height: 1.0,
                  thickness: 1.0,
                  color: colors.ink.withValues(alpha: 0.14),
                ),
                const SizedBox(height: QurafySpacing.space5),
                QfButton(
                  label: l10n.haidPromptYes,
                  variant: QfButtonVariant.light,
                  size: QfButtonSize.lg,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(88.0, 48.0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space5,
                        vertical: QurafySpacing.space3,
                      ),
                      foregroundColor: colors.muted,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.haidPromptNo,
                      style: typography.body.copyWith(
                        color: colors.muted,
                        fontSize: 15.0,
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

/// Penanda horizon siklus monokrom: deret goresan radial melengkung yang
/// menandai tibanya hari perkiraan, selaras dengan bahasa visual dial tracker.
class _MonochromeCycleHorizon extends StatelessWidget {
  final Color inkColor;

  const _MonochromeCycleHorizon({required this.inkColor});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132.0,
      height: 36.0,
      child: CustomPaint(painter: _CycleHorizonPainter(inkColor: inkColor)),
    );
  }
}

class _CycleHorizonPainter extends CustomPainter {
  final Color inkColor;

  const _CycleHorizonPainter({required this.inkColor});

  @override
  void paint(Canvas canvas, Size size) {
    const tickCount = 11;
    final radius = size.width * 0.85;
    final center = Offset(size.width * 0.44, size.height + radius - 22.0);
    const startAngle = -math.pi * 0.68;
    const sweepAngle = math.pi * 0.36;

    for (var i = 0; i < tickCount; i++) {
      final t = i / (tickCount - 1);
      final angle = startAngle + (sweepAngle * t);
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final isArrival = i == tickCount - 1;

      if (isArrival) {
        final dotPos = Offset(
          center.dx + radius * cosA,
          center.dy + radius * sinA,
        );
        final haloPaint = Paint()
          ..color = inkColor.withValues(alpha: 0.20)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(dotPos, 8.0, haloPaint);

        final dotPaint = Paint()
          ..color = inkColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(dotPos, 3.8, dotPaint);
        continue;
      }

      final alpha = 0.20 + (0.45 * t);
      final halfLen = 4.0 + (2.0 * t);
      final p1 = Offset(
        center.dx + (radius - halfLen) * cosA,
        center.dy + (radius - halfLen) * sinA,
      );
      final p2 = Offset(
        center.dx + (radius + halfLen) * cosA,
        center.dy + (radius + halfLen) * sinA,
      );

      final tickPaint = Paint()
        ..color = inkColor.withValues(alpha: alpha)
        ..strokeWidth = 1.6 + (0.6 * t)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CycleHorizonPainter oldDelegate) {
    return oldDelegate.inkColor != inkColor;
  }
}
