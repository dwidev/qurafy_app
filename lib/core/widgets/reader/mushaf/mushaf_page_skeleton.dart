import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../design_system/mushaf_theme.dart';
import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';
import '../../qf_skeleton.dart';
import 'mushaf_ornaments.dart';

/// Kerangka halaman mushaf saat data halaman masih dimuat.
///
/// Satu halaman penuh dengan bingkai yang sama seperti halaman mushaf asli,
/// lalu dipecah menjadi 15 baris skeleton seperti jumlah baris mushaf.
class MushafPageSkeleton extends StatelessWidget {
  final MushafTheme mushafTheme;

  const MushafPageSkeleton({super.key, this.mushafTheme = mushafClassicTheme});

  /// Rasio lebar terhadap tinggi halaman, sama dengan halaman mushaf asli.
  static const double _pageWidthRatio = 0.60;

  /// Jumlah baris dalam satu halaman mushaf Madinah.
  static const int _lineCount = 15;

  @override
  Widget build(BuildContext context) {
    return mushafTheme.wrap(context, Builder(builder: _buildThemedSkeleton));
  }

  Widget _buildThemedSkeleton(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pageWidth = constraints.hasBoundedHeight
                  ? math.min(
                      constraints.maxWidth,
                      constraints.maxHeight * _pageWidthRatio,
                    )
                  : constraints.maxWidth;

              return Center(
                child: SizedBox(
                  width: pageWidth,
                  child: CustomPaint(
                    foregroundPainter: MushafPageFramePainter(
                      color: colors.accent.withValues(alpha: 0.50),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 10.0,
                      ),
                      decoration: BoxDecoration(color: colors.surface),
                      child: QfShimmer(
                        duration: const Duration(milliseconds: 2400),
                        highlightColor: isDark ? colors.edge : colors.surface,
                        child: Column(
                          children: [
                            for (int i = 0; i < _lineCount; i++)
                              Expanded(
                                child: Container(
                                  margin: EdgeInsets.only(top: 10),
                                  child: const QfSkeleton(
                                    height: 12.0,
                                    borderRadius: 3.0,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: QurafySpacing.space1),
          child: Center(
            child: QfSkeleton(width: 24.0, height: 10.0, borderRadius: 3.0),
          ),
        ),
      ],
    );
  }
}
