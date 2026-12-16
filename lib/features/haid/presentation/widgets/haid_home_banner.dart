import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';
import 'package:qurafy_app/core/widgets/cards/qf_surface_card.dart';

import '../bloc/haid_cubit.dart';
import '../bloc/haid_state.dart';

/// Satu baris tenang di beranda saat jeda siklus sedang berjalan.
///
/// Sengaja tanpa kata "haid" karena layar beranda dapat terlihat orang lain.
/// Memakai tanda cincin-jeda ringkas yang terhubung dengan motif dial pada
/// halaman tracker, dan menghilang sepenuhnya saat tidak aktif.
class HaidHomeBanner extends StatelessWidget {
  final HaidCubit? cubit;

  const HaidHomeBanner({super.key, this.cubit});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final resolved =
        cubit ?? (getIt.isRegistered<HaidCubit>() ? getIt<HaidCubit>() : null);
    if (resolved == null) return const SizedBox.shrink();

    return BlocBuilder<HaidCubit, HaidState>(
      bloc: resolved,
      builder: (context, state) {
        if (!state.isActive) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
          child: QfSurfaceCard(
            onTap: () => context.push(AppRouter.haidTrackerPath),
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: QurafySpacing.space3,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40.0),
              child: Row(
                children: [
                  _PausedCycleMark(
                    edgeColor: colors.edge,
                    accentColor: colors.ink,
                    inkColor: colors.ink,
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.haidBannerTitle,
                          style: typography.label.copyWith(
                            color: colors.ink,
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          state.isPlanPaused
                              ? l10n.haidBannerSubtitlePaused
                              : l10n.haidBannerSubtitle,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  Text(
                    l10n.haidBannerAction,
                    style: typography.label.copyWith(
                      color: colors.ink,
                      fontSize: 13.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tanda cincin-jeda tenang berukuran 28dp yang menggabungkan motif busur
/// siklus dan dua garis jeda tipis tanpa kata sensitif maupun ikon generik.
class _PausedCycleMark extends StatelessWidget {
  final Color edgeColor;
  final Color accentColor;
  final Color inkColor;

  const _PausedCycleMark({
    required this.edgeColor,
    required this.accentColor,
    required this.inkColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28.0,
      height: 28.0,
      child: CustomPaint(
        painter: _PausedCycleMarkPainter(
          edgeColor: edgeColor,
          accentColor: accentColor,
          inkColor: inkColor,
        ),
      ),
    );
  }
}

class _PausedCycleMarkPainter extends CustomPainter {
  final Color edgeColor;
  final Color accentColor;
  final Color inkColor;

  const _PausedCycleMarkPainter({
    required this.edgeColor,
    required this.accentColor,
    required this.inkColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2.0, size.height / 2.0);
    final radius = (math.min(size.width, size.height) / 2.0) - 2.0;

    final trackPaint = Paint()
      ..color = edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2.0,
      math.pi * 0.65,
      false,
      arcPaint,
    );

    final barPaint = Paint()
      ..color = inkColor
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 2.6, center.dy - 3.6),
      Offset(center.dx - 2.6, center.dy + 3.6),
      barPaint,
    );
    canvas.drawLine(
      Offset(center.dx + 2.6, center.dy - 3.6),
      Offset(center.dx + 2.6, center.dy + 3.6),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PausedCycleMarkPainter oldDelegate) {
    return oldDelegate.edgeColor != edgeColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.inkColor != inkColor;
  }
}
