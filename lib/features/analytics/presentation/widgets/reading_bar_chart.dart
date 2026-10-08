import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class DailyReadingPoint extends Equatable {
  final String dayLabel; // 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Aha'
  final int minutesRead;
  final bool isToday;
  final bool isTargetMet;

  const DailyReadingPoint({
    required this.dayLabel,
    required this.minutesRead,
    this.isToday = false,
    this.isTargetMet = false,
  });

  @override
  List<Object?> get props => [dayLabel, minutesRead, isToday, isTargetMet];
}

class ReadingBarChart extends StatefulWidget {
  final List<DailyReadingPoint> points;
  final int? maxMinutes;
  final int? targetMinutes;

  /// Menit baca **grup** per titik, paralel dengan [points]. Bila disertakan
  /// dan salah satu nilainya > 0, batang bersangkutan ditampilkan sebagai dua
  /// segmen bertumpuk: bawah = pribadi (`colors.accent`), atas = grup
  /// (`colors.accent` α 0.35). Tinggi total dihitung dari pribadi + grup.
  final List<int>? groupMinutes;

  const ReadingBarChart({
    super.key,
    required this.points,
    this.maxMinutes,
    this.targetMinutes,
    this.groupMinutes,
  });

  @override
  State<ReadingBarChart> createState() => _ReadingBarChartState();
}

class _ReadingBarChartState extends State<ReadingBarChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;

  // Interpolasi tinggi bar: nilai tampil = from + (to - from) * value.
  // Saat backdate, dari = nilai tampil sekarang, bukan nol — tidak ada flicker.
  List<double> _from = const [];
  List<double> _to = const [];
  bool _isFirstRun = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _to = _factorsOf(widget);
    _from = List<double>.filled(_to.length, 0.04);
    _controller.forward().whenComplete(() {
      if (mounted) _isFirstRun = false;
    });
  }

  @override
  void didUpdateWidget(covariant ReadingBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points == widget.points &&
        oldWidget.maxMinutes == widget.maxMinutes &&
        oldWidget.groupMinutes == widget.groupMinutes) {
      return;
    }
    final next = _factorsOf(widget);
    if (next == _to) return;

    // Ambil nilai tampil sekarang sebagai titik awal transisi.
    final t = _curved.value;
    _from = [
      for (var i = 0; i < _to.length; i++) _from[i] + (_to[i] - _from[i]) * t,
    ];
    // Samakan panjang bila jumlah titik berubah (jarang; selalu 7 hari).
    if (_from.length != next.length) {
      _from = List<double>.generate(
        next.length,
        (i) => i < _from.length ? _from[i] : 0.04,
      );
    }
    _to = next;
    _controller.forward(from: 0.0);
  }

  /// Menit grup ke-i (0 bila [groupMinutes] null/lebih pendek dari points).
  int _groupAt(int i) {
    final g = widget.groupMinutes;
    if (g == null || i >= g.length) return 0;
    return g[i];
  }

  /// Total menit titik ke-i (pribadi + grup) — dipakai untuk tinggi batang.
  int _totalAt(int i) => widget.points[i].minutesRead + _groupAt(i);

  /// Total menit satu titik dari [w] — versi statis untuk dipakai di
  /// [_factorsOf] yang menerima `ReadingBarChart` (bukan `widget`).
  static int _totalOf(ReadingBarChart w, int i) {
    final g = w.groupMinutes;
    return w.points[i].minutesRead + (g != null && i < g.length ? g[i] : 0);
  }

  List<double> _factorsOf(ReadingBarChart w) {
    final highest = w.points.isEmpty
        ? 0
        : [for (var i = 0; i < w.points.length; i++) _totalOf(w, i)]
              .reduce(math.max);
    final max = w.maxMinutes ?? (highest > 0 ? highest + 5 : 30);
    return [
      for (var i = 0; i < w.points.length; i++)
        _totalOf(w, i) <= 0 ? 0.04 : (_totalOf(w, i) / max).clamp(0.04, 1.0),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final highestMinutes = widget.points.isEmpty
        ? 0
        : [for (var i = 0; i < widget.points.length; i++) _totalAt(i)]
              .reduce(math.max);
    final effectiveMax =
        widget.maxMinutes ?? (highestMinutes > 0 ? highestMinutes + 5 : 30);
    final hasGroup = widget.groupMinutes != null;
    final targetMinutes = widget.targetMinutes;
    final targetHeightFactor = targetMinutes != null && targetMinutes > 0
        ? (targetMinutes / effectiveMax).clamp(0.05, 1.0)
        : null;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AKTIVITAS MEMBACA MINGGU INI',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Menit / Hari',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          SizedBox(
            height: 18 + 4 + 100 + 8 + 16,
            child: AnimatedBuilder(
              animation: _curved,
              builder: (context, child) {
                final t = _curved.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(widget.points.length, (i) {
                        final point = widget.points[i];
                        final totalMin = _totalAt(i);
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: Opacity(
                              opacity: _isFirstRun ? t : 1.0,
                              child: Center(
                                child: totalMin > 0
                                    ? Text(
                                        '${totalMin}m',
                                        style: typography.caption.copyWith(
                                          color: point.isToday
                                              ? colors.accent
                                              : colors.muted,
                                          fontSize: 10.0,
                                          fontWeight: point.isToday
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                        ),
                                      )
                                    : Text(
                                        '-',
                                        style: typography.caption.copyWith(
                                          color: colors.faint,
                                          fontSize: 10.0,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),

                    SizedBox(
                      height: 100,
                      child: Stack(
                        children: [
                          if (targetHeightFactor != null)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: targetHeightFactor * 100.0,
                              child: CustomPaint(
                                painter: _DashedLinePainter(
                                  color: colors.faint,
                                ),
                                child: const SizedBox(height: 1),
                              ),
                            ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(widget.points.length, (i) {
                              final point = widget.points[i];
                              final from = i < _from.length ? _from[i] : 0.04;
                              final to = i < _to.length ? _to[i] : 0.04;
                              final heightFactor = (from + (to - from) * t)
                                  .clamp(0.04, 1.0);
                              final personal = point.minutesRead;
                              final group = _groupAt(i);
                              final total = personal + group;
                              final isCompleted = total > 0;
                              final meetsTarget = point.isTargetMet;

                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: isCompleted
                                          ? heightFactor
                                          : 0.04,
                                      child: _BarSegments(
                                        personal: personal,
                                        group: group,
                                        isCompleted: isCompleted,
                                        isToday: point.isToday,
                                        meetsTarget: meetsTarget,
                                        hasGroup: hasGroup,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    Row(
                      children: widget.points.map((point) {
                        return Expanded(
                          child: Center(
                            child: Text(
                              point.dayLabel,
                              style: typography.caption.copyWith(
                                color: point.isToday
                                    ? colors.accent
                                    : colors.muted,
                                fontWeight: point.isToday
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 11.0,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
          ),

          if (hasGroup) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                _ChartLegendDot(color: colors.accent, label: 'Pribadi'),
                const SizedBox(width: 12),
                _ChartLegendDot(
                  color: colors.accent.withValues(alpha: 0.35),
                  label: 'Grup',
                ),
              ],
            ),
          ],

          if (targetMinutes != null && targetMinutes > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: CustomPaint(
                    painter: _DashedLinePainter(color: colors.faint),
                    child: const SizedBox(height: 1),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Target $targetMinutes mnt / hari',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Segmen batang tunggal atau bertumpuk. Bila [hasGroup] true dan [group] > 0,
/// batang dibagi menjadi dua segmen vertikal: bawah (pribadi) + atas (grup).
class _BarSegments extends StatelessWidget {
  final int personal;
  final int group;
  final bool isCompleted;
  final bool isToday;
  final bool meetsTarget;
  final bool hasGroup;

  const _BarSegments({
    required this.personal,
    required this.group,
    required this.isCompleted,
    required this.isToday,
    required this.meetsTarget,
    required this.hasGroup,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (!isCompleted) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }

    final baseColor = colors.accent;
    final personalColor = isToday
        ? baseColor
        : meetsTarget
        ? baseColor.withValues(alpha: 0.55)
        : baseColor.withValues(alpha: 0.22);

    final showGroup = hasGroup && group > 0;

    if (!showGroup) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: personalColor,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }

    final personalFlex = personal > 0 ? personal : 0;
    final groupFlex = group > 0 ? group : 0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (groupFlex > 0)
            Expanded(
              flex: groupFlex,
              child: Container(
                width: double.infinity,
                color: colors.accent.withValues(alpha: 0.35),
              ),
            ),
          if (personalFlex > 0)
            Expanded(
              flex: personalFlex,
              child: Container(width: double.infinity, color: personalColor),
            ),
        ],
      ),
    );
  }
}

/// Titik legenda kecil: lingkaran warna + label.
class _ChartLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.0,
          height: 8.0,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  const _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;

    const dashWidth = 4.0;
    const dashGap = 3.0;
    double startX = 0.0;

    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset((startX + dashWidth).clamp(0.0, size.width), 0),
        paint,
      );
      startX += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
