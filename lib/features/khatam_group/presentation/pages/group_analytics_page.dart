import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';

import '../../../../features/analytics/presentation/widgets/reading_bar_chart.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/analytics/group_analytics_bloc.dart';

/// Layar **Analitik grup** — perjalanan kolektif sebuah grup Khatam Bareng.
///
/// Aturan yang dijaga ketat di sini (lihat `docs/khatam-group-ui.md` §2):
///  - **Tanpa peringkat.** Tidak ada urutan "siapa paling rajin", tidak ada
///    daftar penunggak. Kontribusi anggota ditampilkan setara.
///  - **Consent menentukan angka.** Anggota tanpa consent tidak menampilkan
///    angka apa pun — bahkan daftar bacaannya kosong, hanya "Tersembunyi".
///  - **`missed` netral.** Porsi terlewat tidak pernah diwarnai merah/alarm.
///
/// Halaman ini sengaja **selengkap mungkin**: dari satu angka besar (sejauh mana
/// grup melaju), turun ke grafik harian, sebaran porsi, ringkasan bacaan, lalu
/// **rincian bacaan per anggota** sampai ke surah & ayat yang dibaca tiap orang.
///
/// Angka analitik dari [GroupAnalyticsBloc] (sumber tunggalnya §3.20.14);
/// identitas grup yang dipakai di kepala ([groupName], [mode], [memberCount],
/// [viewerIsHost]) dioper pemanggil lewat rute — **bukan** dengan memuat Detail
/// (`GET /groups/{id}`). Payload analitik sendiri **tak** membawa identitas
/// (§3.20.14) dan `memberDetails` mengecualikan anggota tersembunyi bagi
/// non-host, jadi jumlah anggota tak bisa diturunkan darinya.
class GroupAnalyticsPage extends StatelessWidget {
  final String groupId;

  /// Nama grup, dioper pemanggil lewat rute.
  final String? groupName;

  /// Mode grup (`estafet`/`bersama`), dioper pemanggil lewat rute.
  final String? mode;

  /// Jumlah anggota grup (§3.20.0 `memberCount`), dioper pemanggil lewat rute.
  final int? memberCount;

  /// Apakah pemanggil host grup — menentukan apakah bacaan anggota tersembunyi
  /// boleh dibuka ([KhatamMemberDetail.isHidden]).
  final bool viewerIsHost;

  const GroupAnalyticsPage({
    super.key,
    required this.groupId,
    this.groupName,
    this.mode,
    this.memberCount,
    this.viewerIsHost = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupAnalyticsBloc>(param1: groupId)
            ..add(const LoadGroupAnalytics()),
      child: _GroupAnalyticsView(
        groupName: groupName,
        mode: mode,
        memberCount: memberCount,
        viewerIsHost: viewerIsHost,
      ),
    );
  }
}

class _GroupAnalyticsView extends StatelessWidget {
  final String? groupName;
  final String? mode;
  final int? memberCount;
  final bool viewerIsHost;

  const _GroupAnalyticsView({
    required this.groupName,
    required this.mode,
    required this.memberCount,
    required this.viewerIsHost,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Analitik grup',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<GroupAnalyticsBloc, GroupAnalyticsState>(
        builder: (context, analyticsState) {
          final analytics = analyticsState.analytics;
          if (analyticsState.isLoading || analytics == null) {
            return Center(
              child: CircularProgressIndicator(color: colors.accent),
            );
          }
          return _AnalyticsBody(
            groupName: groupName,
            mode: mode,
            memberCount: memberCount,
            viewerIsHost: viewerIsHost,
            analytics: analytics,
          );
        },
      ),
    );
  }
}

class _AnalyticsBody extends StatelessWidget {
  final String? groupName;
  final String? mode;
  final int? memberCount;
  final bool viewerIsHost;
  final KhatamGroupAnalytics analytics;

  const _AnalyticsBody({
    required this.groupName,
    required this.mode,
    required this.memberCount,
    required this.viewerIsHost,
    required this.analytics,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space2,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: [
        // ── Kepala: identitas grup, ringkas & tenang ────────────────────
        Text(
          groupName ?? 'Grup Khatam',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 21.0,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6.0),
        Wrap(
          spacing: 6.0,
          runSpacing: 6.0,
          children: [
            _MetaChip(
              text: KhatamGroupMode.fromWire(mode).label,
              icon: LucideIcons.usersRound,
            ),
            _MetaChip(
              text: '${analytics.progress.length} hari',
              icon: LucideIcons.calendarDays,
            ),
            if (memberCount != null && memberCount! > 0)
              _MetaChip(
                text: '$memberCount anggota',
                icon: LucideIcons.userRound,
              ),
          ],
        ),

        const SizedBox(height: QurafySpacing.space4),

        // ── Hero gelap: inti dalam SATU blok kuat ───────────────────────
        _AnalyticsHero(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── Grafik progres harian — garis target & sorotan hari ini ─────
        _SectionTitle(
          title: 'Progres harian',
          hint:
              '${formatShortDate(analytics.rangeStart)} – '
              '${formatShortDate(analytics.rangeEnd)}',
        ),
        const SizedBox(height: QurafySpacing.space3),
        _ProgressChart(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── Aktivitas mingguan: pribadi vs grup ─────────────────────────
        const _SectionTitle(
          title: 'Aktivitas mingguan',
          hint: 'Pribadi vs grup',
        ),
        const SizedBox(height: QurafySpacing.space3),
        _WeeklyActivitySection(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── Sebaran porsi ───────────────────────────────────────────────
        const _SectionTitle(title: 'Sebaran porsi'),
        const SizedBox(height: QurafySpacing.space3),
        _SlotBreakdown(breakdown: analytics.slots),

        const SizedBox(height: QurafySpacing.space5),

        // ── Ikhtisar bacaan: total ayat, surah, hari aktif ──────────────
        const _SectionTitle(title: 'Ikhtisar bacaan'),
        const SizedBox(height: QurafySpacing.space3),
        _ReadingSummary(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── Detail bacaan per anggota — bagian terlengkap ───────────────
        const _SectionTitle(title: 'Bacaan per anggota'),
        const SizedBox(height: 4.0),
        Text(
          'Ketuk anggota untuk melihat surah & ayat yang dibacanya.',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        for (final detail in analytics.memberDetails) ...[
          _MemberReadingCard(detail: detail, viewerIsHost: viewerIsHost),
          if (detail != analytics.memberDetails.last)
            const SizedBox(height: QurafySpacing.space3),
        ],

        const SizedBox(height: QurafySpacing.space6),

        // ── Kontribusi ringkas — setara, tanpa peringkat ────────────────
        const _SectionTitle(title: 'Ringkasan kontribusi'),
        const SizedBox(height: 4.0),
        Text(
          'Ditampilkan setara, tanpa urutan atau peringkat.',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        _ContributionList(
          contributions: analytics.contributions,
          totalPortions: analytics.slots.total,
          viewerIsHost: viewerIsHost,
        ),
      ],
    );
  }
}

/// Chip kecil metadata di kepala (mode grup, jumlah hari, jumlah anggota).
class _MetaChip extends StatelessWidget {
  final String text;
  final IconData icon;

  const _MetaChip({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.0, color: colors.muted),
          const SizedBox(width: 5.0),
          Text(
            text,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero analitik — permukaan gelap yang menyatukan inti: progres kolektif
/// terkini, delta, dan empat fakta pendukung dalam satu blok.
class _AnalyticsHero extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _AnalyticsHero({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final latest = analytics.latestPercent;
    final delta = analytics.deltaPercent;
    final up = delta >= 0;
    final clamped = latest.clamp(0, 100) / 100.0;
    final totalVerses = analytics.totalVersesRead;

    const onDark = Colors.white;
    final onDarkSoft = Colors.white.withValues(alpha: 0.62);
    final onDarkFaint = Colors.white.withValues(alpha: 0.42);

    return QfPlanSurface(
      padding: const EdgeInsets.all(QurafySpacing.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'KEMAJUAN KELOMPOK',
                style: typography.caption.copyWith(
                  color: onDarkFaint,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.0,
                  letterSpacing: 0.9,
                ),
              ),
              const Spacer(),
              _HeroDeltaPill(delta: delta, up: up),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$latest',
                style: typography.heading.copyWith(
                  color: onDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 44.0,
                  letterSpacing: -1.6,
                ),
              ),
              const SizedBox(width: 2.0),
              Text(
                '%',
                style: typography.heading.copyWith(
                  color: onDarkSoft,
                  fontWeight: FontWeight.w600,
                  fontSize: 20.0,
                ),
              ),
              const SizedBox(width: 10.0),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6.0),
                  child: Text(
                    'terkumpul bersama',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(
                      color: onDarkSoft,
                      fontSize: 12.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          ClipRRect(
            borderRadius: BorderRadius.circular(100.0),
            child: Stack(
              children: [
                Container(
                  height: 8.0,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                FractionallySizedBox(
                  widthFactor: clamped,
                  child: Container(
                    height: 8.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.accent,
                          Color.lerp(colors.accent, Colors.white, 0.35)!,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),
          // Empat fakta pendukung dalam dua baris grid, dipisah garis tipis.
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.flame,
                  value: '${analytics.currentStreak}',
                  unit: 'hari',
                  label: 'rentetan saat ini',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.trophy,
                  value: '${analytics.longestStreak}',
                  unit: 'hari',
                  label: 'rentetan terpanjang',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Container(height: 1.0, color: Colors.white.withValues(alpha: 0.10)),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.activity,
                  value: analytics.averagePortionsPerDay.toStringAsFixed(1),
                  unit: 'porsi',
                  label: 'rata-rata per hari',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.bookOpen,
                  value: _compact(totalVerses),
                  unit: 'ayat',
                  label: 'tuntas dibaca',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Ringkas angka besar (mis. 1.240 → "1,2rb") agar muat di satu baris.
  static String _compact(int n) {
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(1).replaceAll('.', ',')}rb';
    }
    return '$n';
  }
}

/// Satu fakta pendukung di dalam hero gelap: ikon + angka + satuan + label.
class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;
  final String label;
  final Color valueColor;
  final Color labelColor;

  const _HeroStat({
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final iconColor = Colors.white.withValues(alpha: 0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15.0, color: iconColor),
        const SizedBox(height: 7.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.heading.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 19.0,
                ),
              ),
            ),
            const SizedBox(width: 3.0),
            Text(
              unit,
              style: typography.caption.copyWith(
                color: labelColor,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 1.0),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(color: labelColor, fontSize: 10.5),
        ),
      ],
    );
  }
}

/// Garis pemisah tipis antar fakta di hero gelap.
class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.0,
      height: 34.0,
      margin: const EdgeInsets.symmetric(horizontal: QurafySpacing.space3),
      color: Colors.white.withValues(alpha: 0.12),
    );
  }
}

/// Pil perubahan persen — versi untuk permukaan gelap.
class _HeroDeltaPill extends StatelessWidget {
  final int delta;
  final bool up;

  const _HeroDeltaPill({required this.delta, required this.up});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bg = up
        ? colors.accent.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.10);
    final fg = up ? colors.accent : Colors.white.withValues(alpha: 0.75);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? LucideIcons.trendingUp : LucideIcons.minus,
            size: 12.0,
            color: fg,
          ),
          const SizedBox(width: 4.0),
          Text(
            '${up ? '+' : ''}$delta%',
            style: typography.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 11.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grafik progres kolektif: satu batang per hari, dengan **garis target**
/// putus-putus dan **sorotan hari ini**.
class _ProgressChart extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _ProgressChart({required this.analytics});

  static const double _chartHeight = 112.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final points = analytics.progress;
    const target = 100;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _chartHeight,
            child: Stack(
              children: [
                Positioned(
                  top: 0.0,
                  left: 0.0,
                  right: 0.0,
                  child: CustomPaint(
                    painter: _DashedLinePainter(color: colors.edge),
                    child: const SizedBox(height: 1.0),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < points.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.5),
                          child: _Bar(
                            percent: points[i].percent,
                            isToday: i == points.length - 1,
                            maxPercent: target,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ChartLegendDot(
                      color: colors.accent,
                      label: 'Hari ini',
                      strong: true,
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    _ChartLegendDot(
                      color: colors.accent.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 6.0),
                    Flexible(
                      child: Text(
                        'Sebelumnya',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              CustomPaint(
                painter: _DashedLinePainter(color: colors.edge),
                child: const SizedBox(width: 16.0, height: 1.0),
              ),
              const SizedBox(width: 6.0),
              Text(
                'Target 100%',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bagian "Aktivitas mingguan" — batang bertumpuk: pribadi (hijau soft) +
/// grup (hijau pekat).
///
/// Memakai [ReadingBarChart] dengan [ReadingBarChart.groupMinutes] paralel
/// sehingga satu batang menampilkan pribadi & grup sekaligus. Bila belum ada
/// aktivitas tercatat, tampilkan teks netral, bukan chart kosong.
class _WeeklyActivitySection extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _WeeklyActivitySection({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final bars = analytics.weeklyActivity;

    if (bars.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(QurafySpacing.space4),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        child: Text(
          'Belum ada aktivitas mingguan.',
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
      );
    }

    final points = bars
        .map(
          (bar) => DailyReadingPoint(
            dayLabel: bar.day,
            minutesRead: bar.personalDurationMinutes,
            isToday: bar.isToday,
            isTargetMet: false,
          ),
        )
        .toList();
    final groupMinutes = bars.map((bar) => bar.groupDurationMinutes).toList();

    return ReadingBarChart(points: points, groupMinutes: groupMinutes);
  }
}

/// Titik legenda kecil untuk grafik.
class _ChartLegendDot extends StatelessWidget {
  final Color color;
  final String? label;
  final bool strong;

  const _ChartLegendDot({required this.color, this.label, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: strong ? 10.0 : 8.0,
          height: strong ? 10.0 : 8.0,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        if (label != null) ...[
          const SizedBox(width: 6.0),
          Text(
            label!,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

/// Satu batang grafik. Hari ini lebih tegas & lebih gelap; batang lain tenang.
class _Bar extends StatelessWidget {
  final int percent;
  final bool isToday;
  final int maxPercent;

  const _Bar({
    required this.percent,
    required this.isToday,
    required this.maxPercent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final t = (percent / maxPercent).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = (constraints.maxHeight * t).clamp(4.0, constraints.maxHeight);
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: h,
            decoration: BoxDecoration(
              color: isToday
                  ? colors.accent
                  : colors.accent.withValues(alpha: 0.30 + 0.45 * t),
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        );
      },
    );
  }
}

/// Pelukis garis putus-putus horizontal 1 px.
class _DashedLinePainter extends CustomPainter {
  final Color color;

  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0;
    const dash = 3.0;
    const gap = 3.0;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dash).clamp(0.0, size.width), y),
        paint,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Sebaran porsi: bilah bertumpuk + legenda berbaris rapi.
///
/// "Terlewat" memakai abu netral — bukan merah — karena `missed` tidak bermakna
/// "gagal" (`docs` §7).
class _SlotBreakdown extends StatelessWidget {
  final KhatamSlotBreakdown breakdown;

  const _SlotBreakdown({required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final total = breakdown.total;

    final segments = <_LegendItem>[
      _LegendItem('Selesai', breakdown.done, colors.accent),
      _LegendItem(
        'Berjalan',
        breakdown.running,
        colors.accent.withValues(alpha: 0.55),
      ),
      _LegendItem(
        'Terbuka',
        breakdown.open,
        colors.accent.withValues(alpha: 0.22),
      ),
      _LegendItem('Terjadwal', breakdown.scheduled, colors.edge),
      _LegendItem('Terlewat', breakdown.missed, colors.faint),
    ];

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: total == 0
          ? Text(
              'Belum ada porsi terjadwal.',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${breakdown.done}',
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 26.0,
                      ),
                    ),
                    const SizedBox(width: 6.0),
                    Text(
                      'dari $total porsi tuntas',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(100.0),
                  child: SizedBox(
                    height: 10.0,
                    child: Row(
                      children: [
                        for (final seg in segments)
                          if (seg.count > 0)
                            Expanded(
                              flex: seg.count,
                              child: Container(color: seg.color),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                Column(
                  children: [
                    for (final seg in segments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: _LegendRow(
                          label: seg.label,
                          count: seg.count,
                          total: total,
                          color: seg.color,
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Satu item legenda sebaran porsi.
class _LegendItem {
  final String label;
  final int count;
  final Color color;

  _LegendItem(this.label, this.count, this.color);
}

/// Baris legenda: titik warna + label + jumlah + persen.
class _LegendRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _LegendRow({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final pct = total == 0 ? 0 : (count / total * 100).round();
    final dim = count == 0;

    return Row(
      children: [
        Container(
          width: 10.0,
          height: 10.0,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10.0),
        Expanded(
          child: Text(
            label,
            style: typography.caption.copyWith(
              color: dim ? colors.faint : colors.body,
              fontSize: 12.5,
              fontWeight: dim ? FontWeight.w400 : FontWeight.w600,
            ),
          ),
        ),
        Text(
          '$count',
          style: typography.caption.copyWith(
            color: dim ? colors.faint : colors.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6.0),
        SizedBox(
          width: 34.0,
          child: Text(
            '$pct%',
            textAlign: TextAlign.right,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.0,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ikhtisar bacaan kolektif: total ayat, jumlah surah disentuh, hari aktif.
class _ReadingSummary extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _ReadingSummary({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final surahs = analytics.surahsTouched;
    final activeDays = analytics.activeDayCount;

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Surah yang dibaca bersama',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          if (surahs.isEmpty)
            Text(
              'Belum ada bacaan tercatat.',
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
              ),
            )
          else
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: [for (final s in surahs) _SurahChip(number: s)],
            ),
          const SizedBox(height: QurafySpacing.space4),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            children: [
              Expanded(
                child: _SummaryStat(
                  value: '${analytics.totalVersesRead}',
                  label: 'ayat tuntas',
                ),
              ),
              Expanded(
                child: _SummaryStat(
                  value: '${surahs.length}',
                  label: 'surah disentuh',
                ),
              ),
              Expanded(
                child: _SummaryStat(value: '$activeDays', label: 'hari aktif'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chip nama surah: latin + Arab kecil.
class _SurahChip extends StatelessWidget {
  final int number;

  const _SurahChip({required this.number});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final surah = _surah(number);
    if (surah == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            surah.name,
            style: typography.caption.copyWith(
              color: colors.body,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(width: 6.0),
          Text(
            surah.arabicName,
            textDirection: TextDirection.rtl,
            style: typography.arabic.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu angka ringkas di ikhtisar.
class _SummaryStat extends StatelessWidget {
  final String value;
  final String label;

  const _SummaryStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 20.0,
          ),
        ),
        const SizedBox(height: 1.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }
}

/// Kartu bacaan satu anggota — bisa dibuka-tutup untuk melihat rinciannya.
///
/// Anggota tanpa consent → kartu tertutup rapat: tanpa angka, tanpa daftar.
class _MemberReadingCard extends StatefulWidget {
  final KhatamMemberDetail detail;

  /// `true` bila penonton host — membuka gerbang consent (host melihat semua).
  final bool viewerIsHost;

  const _MemberReadingCard({required this.detail, this.viewerIsHost = false});

  @override
  State<_MemberReadingCard> createState() => _MemberReadingCardState();
}

class _MemberReadingCardState extends State<_MemberReadingCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final detail = widget.detail;
    final member = detail.member;
    final isMe = member.isMe;
    final hidden = detail.isHidden(viewerIsHost: widget.viewerIsHost);
    final canExpand = !hidden && detail.readings.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Kepala kartu: avatar, nama, ringkas ────────────────────────
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
              onTap: canExpand
                  ? () => setState(() => _expanded = !_expanded)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(QurafySpacing.space4),
                child: Row(
                  children: [
                    _InitialAvatar(member: member, isMe: isMe, hidden: hidden),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  isMe ? 'Kamu' : member.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.body.copyWith(
                                    color: colors.ink,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              if (member.isHost) ...[
                                const SizedBox(width: 6.0),
                                const _HostTag(),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3.0),
                          Text(
                            _subtitle(detail),
                            style: typography.caption.copyWith(
                              color: hidden ? colors.faint : colors.muted,
                              fontSize: 12.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: QurafySpacing.space2),
                    if (canExpand)
                      AnimatedRotation(
                        turns: _expanded ? 0.25 : 0.0,
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          LucideIcons.chevronRight,
                          size: 18.0,
                          color: colors.faint,
                        ),
                      )
                    else if (hidden)
                      Icon(LucideIcons.eyeOff, size: 16.0, color: colors.faint)
                    else
                      Icon(
                        LucideIcons.circleDashed,
                        size: 16.0,
                        color: colors.faint,
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ── Rincian bacaan: muncul saat dibuka ─────────────────────────
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 180),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                0.0,
                QurafySpacing.space4,
                QurafySpacing.space2,
              ),
              child: Column(
                children: [
                  Container(height: 1.0, color: colors.edgeSoft),
                  const SizedBox(height: QurafySpacing.space3),
                  for (final reading in detail.readings)
                    _ReadingRow(reading: reading),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _subtitle(KhatamMemberDetail detail) {
    if (detail.isHidden(viewerIsHost: widget.viewerIsHost)) {
      return 'Progres disembunyikan';
    }
    if (detail.readings.isEmpty) return 'Belum ada bacaan tercatat';
    return '${detail.portionsDone}/${detail.readings.length} porsi tuntas · '
        '${detail.versesRead} ayat';
  }
}

/// Satu baris bacaan: status, rentang ayat (latin + Arab), waktu & jumlah ayat.
class _ReadingRow extends StatelessWidget {
  final KhatamReadingDetail reading;

  const _ReadingRow({required this.reading});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final status = _statusStyle(reading.status, colors);
    final arabic = _surahArabic(reading.start?.surah);
    final meta = _metaLine(reading);

    return Padding(
      padding: const EdgeInsets.only(bottom: QurafySpacing.space3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ikon status kecil — konsisten dengan kartu riwayat sesi.
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: Container(
              width: 22.0,
              height: 22.0,
              decoration: BoxDecoration(
                color: status.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              ),
              child: Icon(
                _statusIcon(reading.status),
                size: 13.0,
                color: status.color == colors.edge ? colors.muted : status.color,
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reading.verseRange,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.0,
                        ),
                      ),
                    ),
                    if (arabic != null) ...[
                      const SizedBox(width: 8.0),
                      Text(
                        arabic,
                        textDirection: TextDirection.rtl,
                        style: typography.arabic.copyWith(
                          color: colors.muted,
                          fontSize: 13.5,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3.0),
                Row(
                  children: [
                    _StatusPill(label: status.label, color: status.color),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 11.0,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "20 ayat · hal. 3 · Juz 1 · 05:00 – 14:00 · 1 hari lalu" — hanya bagian yang tersedia.
  String _metaLine(KhatamReadingDetail r) {
    final parts = <String>[];
    if (r.verseCount != null) parts.add('${r.verseCount} ayat');
    if (r.page != null) parts.add('hal. ${r.page}');
    if (r.juz != null) parts.add('Juz ${r.juz}');
    if (r.timeRange.isNotEmpty) parts.add(r.timeRange);
    parts.add(formatRelativeDay(r.date));
    return parts.join(' · ');
  }
}

/// Pil status bacaan kecil.
class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          color: color == colors.edge ? colors.muted : color,
          fontWeight: FontWeight.w700,
          fontSize: 9.5,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Warna & label untuk status bacaan. Semua netral-aksen — tak ada merah.
({Color color, String label}) _statusStyle(
  KhatamReadingStatus status,
  QurafyColors colors,
) {
  switch (status) {
    case KhatamReadingStatus.done:
      return (color: colors.accent, label: status.label);
    case KhatamReadingStatus.running:
      return (color: colors.accent.withValues(alpha: 0.6), label: status.label);
    case KhatamReadingStatus.open:
      return (color: colors.edge, label: status.label);
    case KhatamReadingStatus.scheduled:
      return (color: colors.edge, label: status.label);
    case KhatamReadingStatus.missed:
      return (color: colors.faint, label: status.label);
  }
}

/// Ikon kecil per status bacaan, sejalan dengan [_StatusPill].
IconData _statusIcon(KhatamReadingStatus status) {
  switch (status) {
    case KhatamReadingStatus.done:
      return LucideIcons.checkCheck;
    case KhatamReadingStatus.running:
      return LucideIcons.loader;
    case KhatamReadingStatus.scheduled:
      return LucideIcons.calendarClock;
    case KhatamReadingStatus.missed:
      return LucideIcons.minus;
    case KhatamReadingStatus.open:
      return LucideIcons.circle;
  }
}

/// Daftar Ringkasan kontribusi — setara, tanpa peringkat.
class _ContributionList extends StatelessWidget {
  final List<KhatamMemberContribution> contributions;
  final int totalPortions;

  /// `true` bila penonton host — membuka gerbang consent.
  final bool viewerIsHost;

  const _ContributionList({
    required this.contributions,
    required this.totalPortions,
    this.viewerIsHost = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (contributions.isEmpty) {
      return Text(
        'Belum ada anggota.',
        style: context.typography.caption.copyWith(
          color: colors.muted,
          fontSize: 12.5,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < contributions.length; i++) ...[
            _ContributionRow(
              contribution: contributions[i],
              totalPortions: totalPortions,
              viewerIsHost: viewerIsHost,
            ),
            if (i < contributions.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 60.0),
                child: Divider(
                  height: 1.0,
                  thickness: 1.0,
                  color: colors.edgeSoft,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris kontribusi — setara, tanpa nomor urut atau peringkat.
class _ContributionRow extends StatelessWidget {
  final KhatamMemberContribution contribution;
  final int totalPortions;

  const _ContributionRow({
    required this.contribution,
    required this.totalPortions,
    this.viewerIsHost = false,
  });

  /// `true` bila penonton host — membuka gerbang consent.
  final bool viewerIsHost;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final member = contribution.member;
    final visible = member.visibleProgress(viewerIsHost: viewerIsHost);
    final isMe = member.isMe;
    // Diri sendiri & host selalu terlihat; hanya anggota lain tanpa consent yang
    // disembunyikan.
    final hidden = !isMe && !viewerIsHost && !member.hasConsent;

    return Padding(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Row(
        children: [
          _InitialAvatar(member: member, isMe: isMe, hidden: hidden),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isMe ? 'Kamu' : member.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.0,
                        ),
                      ),
                    ),
                    if (member.isHost) ...[
                      const SizedBox(width: 6.0),
                      const _HostTag(),
                    ],
                  ],
                ),
                const SizedBox(height: 6.0),
                if (hidden)
                  Row(
                    children: [
                      Icon(LucideIcons.eyeOff, size: 13.0, color: colors.faint),
                      const SizedBox(width: 5.0),
                      Flexible(
                        child: Text(
                          'Progres disembunyikan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 12.0,
                          ),
                        ),
                      ),
                    ],
                  )
                else ...[
                  _PortionBar(
                    done: contribution.portionsDone,
                    total: totalPortions,
                  ),
                  const SizedBox(height: 5.0),
                  Text(
                    '${contribution.portionsDone} porsi tuntas · '
                    '${contribution.portionsTaken} diambil',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (visible != null) ...[
            const SizedBox(width: QurafySpacing.space3),
            Text(
              '$visible%',
              style: typography.body.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.w700,
                fontSize: 15.0,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bilah porsi tipis: bagian anggota ini dari total porsi bersama.
class _PortionBar extends StatelessWidget {
  final int done;
  final int total;

  const _PortionBar({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final t = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(100.0),
      child: Stack(
        children: [
          Container(height: 5.0, color: colors.edgeSoft),
          FractionallySizedBox(
            widthFactor: t,
            child: Container(height: 5.0, color: colors.accent),
          ),
        ],
      ),
    );
  }
}

/// Avatar inisial kecil. Anggota tersembunyi → ikon mata, bukan inisial.
class _InitialAvatar extends StatelessWidget {
  final KhatamGroupMember member;
  final bool isMe;
  final bool hidden;

  const _InitialAvatar({
    required this.member,
    required this.isMe,
    required this.hidden,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: 36.0,
      height: 36.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isMe ? colors.accentSoft : colors.edgeSoft,
        shape: BoxShape.circle,
      ),
      child: hidden
          ? Icon(LucideIcons.eyeOff, size: 14.0, color: colors.faint)
          : Text(
              member.initials,
              style: typography.caption.copyWith(
                color: isMe ? colors.accent : colors.muted,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
    );
  }
}

/// Penanda kecil "Host" di samping nama.
class _HostTag extends StatelessWidget {
  const _HostTag();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
      ),
      child: Text(
        'HOST',
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.w700,
          fontSize: 9.0,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Judul bagian kecil, huruf kapital berspasi, dengan keterangan kanan opsional.
class _SectionTitle extends StatelessWidget {
  final String title;
  final String? hint;

  const _SectionTitle({required this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title.toUpperCase(),
          style: typography.caption.copyWith(
            color: colors.faint,
            fontWeight: FontWeight.bold,
            fontSize: 10.0,
            letterSpacing: 0.8,
          ),
        ),
        if (hint != null) ...[
          const Spacer(),
          Flexible(
            child: Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Model surah dari nomor, atau `null` bila di luar jangkauan.
SurahModel? _surah(int number) {
  if (number < 1 || number > quranSurahs.length) return null;
  return quranSurahs[number - 1];
}

/// Nama surah Arab dari nomor, bila valid.
String? _surahArabic(int? number) {
  if (number == null) return null;
  return _surah(number)?.arabicName;
}
