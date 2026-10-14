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

import '../../../analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/analytics/group_analytics_bloc.dart';
import '../utils/group_consistency_calendar.dart';
import '../widgets/group_prayer_time_card.dart';
import '../widgets/group_weekly_activity_card.dart';

/// Layar **Analitik grup** — perjalanan kolektif sebuah grup Khatam Bareng.
///
/// Aturan yang dijaga ketat di sini (lihat `docs/khatam-group-ui.md` §2):
///  - **Tanpa peringkat.** Tidak ada urutan "siapa paling rajin", tidak ada
///    daftar penunggak. Kontribusi anggota ditampilkan setara.
///  - **Consent menentukan angka.** Anggota tanpa consent tidak menampilkan
///    angka apa pun — bahkan daftar bacaannya kosong, hanya "Tersembunyi".
///  - **`missed` netral.** Porsi terlewat tidak pernah diwarnai merah/alarm.
///
/// Halaman ini disusun **dari kesimpulan ke rincian**, bukan sekadar tumpukan
/// tabel angka:
///  1. **Ringkasan** — satu kalimat bahasa manusia + tiga angka kunci yang
///     cakupannya jelas (kemajuan, ayat dibaca bersama, porsi tuntas).
///  2. **Kemajuan** — grafik kumulatif + irama harian (satu-satunya grafik
///     tren; dibuka dengan kalimat pembacaan).
///  3. **Sebaran porsi** — di mana porsi berada saat ini, dengan penjelasan
///     maknanya, bukan hanya angka.
///  4. **Aktivitas mingguan** — kartu menit baca grup per hari (versi grup dari
///     kartu personal), lengkap total waktu mingguan.
///  5. **Waktu tilawah grup** — sebaran jam sesi baca grup menurut waktu sholat
///     (dari `startedAt` sesi asli), menjawab "kapan kami paling sering baca".
///  6. **Konsistensi grup** — kalender satu bulan: hari aktif vs hari sepi.
///  7. **Anggota** — SATU kartu per anggota yang menggabungkan bacaan & porsi
///     (sebelumnya dua seksi terpisah mengulang informasi yang sama).
///
/// Kartu yang datanya kosong menampilkan pesan jujur ("Belum ada …"), bukan
/// grafik kosong.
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

        // ── RINGKASAN: kesimpulan dulu, angka mendukung ────────────────
        _SummaryPanel(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── KEMAJUAN: satu-satunya grafik tren ─────────────────────────
        _SectionTitle(
          title: 'Kemajuan grup',
          hint:
              '${formatShortDate(analytics.rangeStart)} – '
              '${formatShortDate(analytics.rangeEnd)}',
        ),
        const SizedBox(height: QurafySpacing.space3),
        _ProgressChart(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── SEBARAN PORSI: di mana porsi berada + maknanya ─────────────
        const _SectionTitle(title: 'Sebaran porsi'),
        const SizedBox(height: QurafySpacing.space3),
        _SlotBreakdown(breakdown: analytics.slots),

        const SizedBox(height: QurafySpacing.space5),

        // ── AKTIVITAS MINGGUAN: menit membaca grup per hari ────────────
        _WeeklyActivitySection(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── WAKTU TILAWAH: jam sesi baca grup menurut waktu sholat ─────
        const _SectionTitle(title: 'Waktu tilawah grup'),
        const SizedBox(height: QurafySpacing.space3),
        GroupPrayerTimeCard(distribution: analytics.prayerDistribution),

        const SizedBox(height: QurafySpacing.space5),

        // ── KONSISTENSI: kalender hari aktif grup (satu bulan) ─────────
        const _SectionTitle(title: 'Konsistensi grup'),
        const SizedBox(height: QurafySpacing.space3),
        _GroupConsistencySection(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── ANGGOTA: satu kartu per orang (bacaan + porsi) ────────────
        if (analytics.memberDetails.isNotEmpty) ...[
          const _SectionTitle(title: 'Anggota'),
          const SizedBox(height: 4.0),
          Text(
            'Ketuk anggota untuk melihat surah & ayat yang dibacanya.',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          _MemberList(
            details: analytics.memberDetails,
            contributions: analytics.contributions,
            totalPortions: analytics.slots.total,
            viewerIsHost: viewerIsHost,
          ),
        ],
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

/// Panel **Ringkasan** — kesimpulan dalam bahasa manusia dulu, lalu tiga angka
/// kunci yang cakupannya **dinyatakan jelas** supaya tak tertukar.
///
/// Sebelumnya blok ini menampilkan "3,9rb ayat tuntas dibaca" tanpa menjelaskan
/// bahwa itu **jumlah seluruh anggota** — sehingga mudah disalahpahami sebagai
/// angka satu orang. Sekarang tiap angka punya label yang menyebut cakupannya
/// ("ayat dibaca bersama", "porsi tuntas"), dan kalimat utama menyebut subjek
/// dengan gamblang ("Grup sudah menuntaskan X%").
class _SummaryPanel extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _SummaryPanel({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final latest = analytics.latestPercent;
    final delta = analytics.deltaPercent;
    final up = delta >= 0;
    final clamped = latest.clamp(0, 100) / 100.0;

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
                'RINGKASAN GRUP',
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
          // ── Kalimat kesimpulan: subjek disebut jelas ("Grup ...") ──────
          Text(
            _headline(analytics),
            style: typography.body.copyWith(
              color: onDark,
              fontWeight: FontWeight.w600,
              fontSize: 15.5,
              height: 1.35,
            ),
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
                    'kemajuan grup',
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
          // ── Tiga angka kunci, tiap label menyebut cakupannya ──────────
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.bookOpen,
                  value: _compact(analytics.totalVersesRead),
                  unit: 'ayat',
                  label: 'dibaca bersama',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.checkCheck,
                  value: '${analytics.slots.done}',
                  unit: 'porsi',
                  label: 'tuntas',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.usersRound,
                  value: '${analytics.contributions.length}',
                  unit: 'orang',
                  label: 'terlibat',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Container(height: 1.0, color: Colors.white.withValues(alpha: 0.10)),
          const SizedBox(height: QurafySpacing.space4),
          // ── Tiga fakta irama, seragam bobotnya ─────────────────────────
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.flame,
                  value: '${analytics.currentStreak}',
                  unit: 'hari',
                  label: 'rentetan kini',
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
                  label: 'terpanjang',
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.activity,
                  value: analytics.averagePortionsPerDay.toStringAsFixed(1),
                  unit: 'porsi',
                  label: 'rata-rata/hari',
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

  /// Kalimat kesimpulan: menyebut subjek dan arah perjalanan grup.
  static String _headline(KhatamGroupAnalytics a) {
    if (a.progress.isEmpty) {
      return 'Perjalanan grup akan terlihat setelah ada bacaan tuntas.';
    }
    final since = _shortDate(a.progress.first.date);
    if (a.activeDayCount <= 1) {
      return 'Grup baru mulai — perjalanan dihitung dari $since.';
    }
    final delta = a.deltaPercent;
    if (delta <= 0) {
      return 'Grup menuntaskan ${a.latestPercent}% sejak $since.';
    }
    return 'Grup naik $delta poin sejak $since, kini ${a.latestPercent}%.';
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

/// Panel "Kemajuan grup": **batang kumulatif** (naik terus) + garis
/// penyelesaian harian di atas satu sumbu hari, dengan garis bantu dan sumbu
/// berlabel supaya skalanya terbaca, bukan ditebak.
///
/// Redesain ini menjawab keluhan "grafik susah dimengerti" sekaligus "batangnya
/// tak terlihat naik":
///  - **Kalimat pembacaan** dalam bahasa manusia lebih dulu, grafik mendukung.
///  - **Sumbu Y adaptif**: di grup yang baru mulai, nilai 1–6% tak akan terlihat
///    bila skala dipaku 0–100%. Karena itu sumbu atas = kelipatan 20 terdekat di
///    atas puncak nilai, dengan lantai 20%. Batang jadi terlihat menanjak; label
///    sumbu menyebut angka sebenarnya (mis. "20%") sehingga jelas ini skala
///    ter-zoom, bukan skala penuh. Grup yang sudah jauh maju tetap 0–100%.
///  - **Garis target 100%** digambar hanya bila skala memang mencapai 100%.
///  - **Garis harian hanya tampil saat skala penuh (`axisMax == 100`)**: di grup
///    baru garis itu selalu mulai dari ~100% hari pertama lalu turun, sehingga
///    terbaca seolah grup "menurun" — padahal bukan. Jadi ia disembunyikan.
///
/// Garis harian dipetakan ke slot batang lewat **tanggal**: hanya hari yang
/// punya data (lihat [KhatamGroupAnalytics.dailyCompletion]) yang tampil, dan
/// segmen digambar hanya antara dua slot berurutan yang keduanya berisi — jadi
/// tak ada garis yang mengarang nilai di hari tanpa bacaan.
class _ProgressChart extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _ProgressChart({required this.analytics});

  static const double _chartHeight = 128.0;

  /// Batas lantai skala Y — grup baru tetap terlihat batangnya.
  static const int _minAxisMax = 20;

  /// Sumbu atas: kelipatan 20 terdekat di atas puncak nilai, minimal
  /// [_minAxisMax].
  ///
  /// 6%  → 20   (grup baru; batang terlihat naik)
  /// 42% → 60
  /// 90% → 100  (skala penuh)
  static int _axisMaxFor(int peak) {
    final clamped = peak.clamp(_minAxisMax, 100);
    return ((clamped + 19) ~/ 20) * 20;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final points = analytics.progress;

    final isEmpty = points.isEmpty;

    final peak = points.fold<int>(0, (m, p) => p.percent > m ? p.percent : m);
    final axisMax = _axisMaxFor(peak);
    final isFullScale = axisMax >= 100;
    // Garis bantu tengah pada setengah skala.
    final midLabel = '${axisMax ~/ 2}%';

    // Nilai harian per slot batang (null = hari itu tak punya data bacaan).
    final dailyByDay = {
      for (final d in analytics.dailyCompletion)
        DateTime(d.date.year, d.date.month, d.date.day): d.percent,
    };
    final dailyY = [
      for (final p in points)
        dailyByDay[DateTime(p.date.year, p.date.month, p.date.day)],
    ];
    // Hanya tampil pada skala penuh; di grup baru garis ini menyesatkan
    // (lihat doc-comment kelas).
    final hasDaily = isFullScale && dailyY.any((v) => v != null);

    final legendStyle = typography.caption.copyWith(
      color: colors.faint,
      fontSize: 10.5,
    );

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
          // ── Kalimat pembacaan: jawab pertanyaannya lebih dulu, grafik
          //    hanya mendukung. Bila belum ada data, ajak dengan tenang.
          Text(
            isEmpty
                ? 'Belum ada kemajuan tercatat.'
                : 'Grup sudah menuntaskan ${analytics.latestPercent}%',
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!isEmpty) ...[
            const SizedBox(height: 2.0),
            Text(
              _readingSubtitle(analytics),
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.5,
              ),
            ),
          ],
          const SizedBox(height: QurafySpacing.space4),

          if (isEmpty)
            _EmptyProgress(colors: colors, typography: typography)
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Sumbu Y: label persen sejajar garis bantu.
                  SizedBox(
                    width: 30.0,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0.0,
                          right: 4.0,
                          child: Text('$axisMax%', style: legendStyle),
                        ),
                        Positioned(
                          top: _chartHeight / 2 - 7.0,
                          right: 4.0,
                          child: Text(midLabel, style: legendStyle),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: _chartHeight,
                      child: Stack(
                        children: [
                          // Garis bantu tengah (samar) — memberi rasa skala.
                          Positioned(
                            top: _chartHeight / 2,
                            left: 0.0,
                            right: 0.0,
                            child: Container(
                              height: 1.0,
                              color: colors.edgeSoft,
                            ),
                          ),
                          // Garis target 100% (putus-putus) hanya di skala penuh.
                          if (isFullScale)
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
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1.5,
                                    ),
                                    child: _Bar(
                                      percent: points[i].percent,
                                      isToday: i == points.length - 1,
                                      maxPercent: axisMax,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          // Garis penyelesaian harian di atas batang, memakai
                          // lebar slot yang sama (Row di atas) agar X sejajar.
                          if (hasDaily)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _DailyLinePainter(
                                    values: dailyY,
                                    maxPercent: axisMax,
                                    color: colors.accent,
                                    surfaceColor: colors.surface,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Sumbu X: tanggal awal & akhir, supaya rentang waktunya jelas.
          if (!isEmpty) ...[
            const SizedBox(height: 6.0),
            Padding(
              padding: const EdgeInsets.only(left: 30.0),
              child: Row(
                children: [
                  Text(_shortDate(points.first.date), style: legendStyle),
                  const Spacer(),
                  Text('Hari ini', style: legendStyle),
                ],
              ),
            ),
          ],

          // ── Legend bermakna: sebut artinya, bukan cuma warnanya. Hanya
          //    relevan saat ada seri; keadaan kosong cukup ajakannya saja.
          if (!isEmpty) ...[
            const SizedBox(height: QurafySpacing.space3),
            Wrap(
              spacing: QurafySpacing.space4,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _LegendEntry(
                  swatch: _LegendSwatch.box(colors.accent),
                  label: 'Kemajuan kumulatif',
                  style: legendStyle,
                ),
                if (hasDaily)
                  _LegendEntry(
                    swatch: _LegendSwatch.line(colors.accent),
                    label: 'Bacaan tuntas tiap hari',
                    style: legendStyle,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Kalimat pendukung di bawah angka utama: seberapa banyak naik, sejak kapan.
  static String _readingSubtitle(KhatamGroupAnalytics a) {
    final delta = a.deltaPercent;
    final since = _shortDate(a.progress.first.date);
    if (a.activeDayCount <= 1) {
      return 'Baru mulai pada $since';
    }
    if (delta <= 0) {
      return 'Tercatat sejak $since';
    }
    return 'Naik $delta poin sejak $since';
  }
}

/// `5 Sep` — label hari ringkas untuk sumbu & kalimat ringkasan.
String _shortDate(DateTime dt) => '${dt.day} ${indoMonthShort(dt.month)}';

/// Keadaan kosong panel kemajuan — tenang, tanpa grafik kosong yang
/// membingungkan.
class _EmptyProgress extends StatelessWidget {
  final QurafyColors colors;
  final QurafyTypography typography;

  const _EmptyProgress({required this.colors, required this.typography});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Kemajuan grup akan muncul di sini setelah ada bacaan tuntas.',
      style: typography.caption.copyWith(color: colors.muted, fontSize: 12.0),
    );
  }
}

/// Satu entri legend: swatch + label bermakna.
class _LegendEntry extends StatelessWidget {
  final Widget swatch;
  final String label;
  final TextStyle style;

  const _LegendEntry({
    required this.swatch,
    required this.label,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 6.0),
        Text(label, style: style),
      ],
    );
  }
}

/// Swatch legend — kotak (untuk seri batang) atau potongan garis (untuk seri
/// garis), meniru bentuk seri aslinya agar segera dikenali.
class _LegendSwatch extends StatelessWidget {
  final bool isLine;
  final Color color;

  const _LegendSwatch._(this.color, this.isLine);

  factory _LegendSwatch.box(Color color) => _LegendSwatch._(color, false);
  factory _LegendSwatch.line(Color color) => _LegendSwatch._(color, true);

  @override
  Widget build(BuildContext context) {
    if (isLine) {
      return CustomPaint(
        size: const Size(16.0, 10.0),
        painter: _DailyLegendPainter(color: color),
      );
    }
    return Container(
      width: 10.0,
      height: 10.0,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2.0),
      ),
    );
  }
}

/// Pelukis swatch legend seri **garis**: potongan garis dengan satu titik di
/// tengah, meniru tampilan seri harian di grafik.
class _DailyLegendPainter extends CustomPainter {
  final Color color;

  _DailyLegendPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    canvas.drawCircle(Offset(size.width / 2, y), 2.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DailyLegendPainter old) => old.color != color;
}

/// Satu batang grafik: gradasi vertikal (muda di puncak → pekat di dasar).
/// Batang lebih tinggi tampil lebih pekat; hari ini selalu penuh & menonjol.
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
    final isDark = context.theme.brightness == Brightness.dark;
    final t = (percent / maxPercent).clamp(0.0, 1.0);

    // Gradasi batang vertikal (muda di puncak → pekat di dasar), senada dengan
    // `ReadingBarChart` di layar lain supaya bahasa visualnya konsisten.
    final bright = isDark
        ? const Color(0xFF86EFAC)
        : const Color(0xFF4ADE80);
    final deep = isDark ? const Color(0xFF22C55E) : const Color(0xFF16A34A);

    // Batang yang lebih tinggi tampil lebih pekat — "makin maju, makin tegas",
    // sementara hari ini selalu penuh agar menonjol.
    final strength = isToday ? 1.0 : 0.45 + 0.55 * t;
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(colors.surface, bright, strength)!,
        Color.lerp(colors.surface, deep, strength)!,
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = (constraints.maxHeight * t).clamp(4.0, constraints.maxHeight);
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: h,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        );
      },
    );
  }
}

/// Pelukis garis penyelesaian harian di atas batang kumulatif.
///
/// [values] sejajar 1:1 dengan slot batang; `null` berarti hari itu tak punya
/// data dan garis **diputus** di situ (tidak disambung melewatinya) supaya tak
/// mengarang nilai. Tiap titik berisi digambar sebagai bulatan kecil ber-ring
/// warna permukaan agar terbaca di atas batang.
class _DailyLinePainter extends CustomPainter {
  final List<int?> values;
  final int maxPercent;
  final Color color;
  final Color surfaceColor;

  _DailyLinePainter({
    required this.values,
    required this.maxPercent,
    required this.color,
    required this.surfaceColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) return;

    final n = values.length;
    final slot = size.width / n;
    double cx(int i) => slot * (i + 0.5);
    double cy(int percent) =>
        size.height * (1.0 - (percent / maxPercent).clamp(0.0, 1.0));

    // Batas bawah: jangan menempel tepi supaya bulatan titik tak terpotong.
    const inset = 3.0;
    double yOf(int percent) =>
        cy(percent).clamp(inset, size.height - inset);

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final dotFill = Paint()..color = color;
    final dotRing = Paint()
      ..color = surfaceColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Segmen hanya antara dua slot berurutan yang keduanya punya nilai.
    Offset? prev;
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v == null) {
        prev = null; // putus garis di celah data
        continue;
      }
      final here = Offset(cx(i), yOf(v));
      if (prev != null) {
        canvas.drawLine(prev, here, linePaint);
      }
      canvas.drawCircle(here, 3.0, dotFill);
      canvas.drawCircle(here, 3.0, dotRing);
      prev = here;
    }
  }

  @override
  bool shouldRepaint(covariant _DailyLinePainter old) =>
      old.values != values ||
      old.maxPercent != maxPercent ||
      old.color != color ||
      old.surfaceColor != surfaceColor;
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

  /// Kalimat makna sebaran: menjelaskan "seberapa jauh" dan "apa yang tersisa"
  /// dalam bahasa manusia, supaya angka tak perlu ditafsir sendiri.
  static String _slotMeaning(KhatamSlotBreakdown b, int total) {
    if (total == 0) return '';
    final pct = (b.done * 100 / total).round();
    if (b.done == total) {
      return 'Seluruh porsi sudah dituntaskan.';
    }
    final remaining = total - b.done;
    if (b.running > 0) {
      return '$pct% tuntas — ${b.running} porsi sedang berjalan, '
          '$remaining lagi menunggu.';
    }
    return '$pct% tuntas — $remaining porsi lagi menunggu giliran.';
  }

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
                const SizedBox(height: 4.0),
                // Kalimat makna: apa arti sebaran ini, bukan cuma angkanya.
                Text(
                  _slotMeaning(breakdown, total),
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 11.5,
                  ),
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

/// Daftar **Anggota** — satu kartu per orang, menggabungkan:
///  - ringkasan porsi (`.portionsDone` dari `contributions`, setara, tanpa
///    peringkat), dan
///  - rincian bacaan (dari `memberDetails`, bisa dibuka).
///
/// Sebelumnya dua seksi terpisah ("Bacaan per anggota" & "Ringkasan kontribusi")
/// mengulang informasi anggota yang sama; di sini keduanya disatukan per orang
/// supaya tak perlu menggulir dua kali untuk memahami satu anggota.
///
/// [contributions] dipetakan lewat **id anggota**; anggota yang hanya muncul di
/// satu sisi tetap ditampilkan (kolom yang tidak ada cukup disembunyikan),
/// sehingga tak ada orang yang hilang karena sumbernya tak sinkron.
class _MemberList extends StatelessWidget {
  final List<KhatamMemberDetail> details;
  final List<KhatamMemberContribution> contributions;
  final int totalPortions;
  final bool viewerIsHost;

  const _MemberList({
    required this.details,
    required this.contributions,
    required this.totalPortions,
    required this.viewerIsHost,
  });

  @override
  Widget build(BuildContext context) {
    // Peta kontribusi by-member untuk digabungkan ke kartu detail.
    final byId = {for (final c in contributions) c.member.id: c};

    return Column(
      children: [
        for (final detail in details) ...[
          _MemberCard(
            detail: detail,
            contribution: byId[detail.member.id],
            totalPortions: totalPortions,
            viewerIsHost: viewerIsHost,
          ),
          if (detail != details.last) const SizedBox(height: QurafySpacing.space3),
        ],
      ],
    );
  }
}

/// Kartu satu anggota: kepala (avatar, nama, ringkas) → bar porsi → rincian
/// bacaan saat dibuka. Anggota tanpa consent → tanpa angka, tanpa daftar.
class _MemberCard extends StatefulWidget {
  final KhatamMemberDetail detail;

  /// Kontribusi anggota ini (porsi). `null` bila tak ada di daftar kontribusi.
  final KhatamMemberContribution? contribution;

  /// Total porsi bersama — dasar bilah porsi.
  final int totalPortions;

  /// `true` bila penonton host — membuka gerbang consent.
  final bool viewerIsHost;

  const _MemberCard({
    required this.detail,
    required this.contribution,
    required this.totalPortions,
    this.viewerIsHost = false,
  });

  @override
  State<_MemberCard> createState() => _MemberCardState();
}

class _MemberCardState extends State<_MemberCard> {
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _InitialAvatar(
                          member: member,
                          isMe: isMe,
                          hidden: hidden,
                        ),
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
                          Icon(
                            LucideIcons.eyeOff,
                            size: 16.0,
                            color: colors.faint,
                          )
                        else
                          Icon(
                            LucideIcons.circleDashed,
                            size: 16.0,
                            color: colors.faint,
                          ),
                      ],
                    ),
                    // ── Bar porsi (bila ada) — bagian kontribusi anggota ──
                    if (!hidden && widget.contribution != null) ...[
                      const SizedBox(height: QurafySpacing.space3),
                      _PortionBar(
                        done: widget.contribution!.portionsDone,
                        total: widget.totalPortions,
                      ),
                      const SizedBox(height: 5.0),
                      Text(
                        '${widget.contribution!.portionsDone} porsi tuntas · '
                        '${widget.contribution!.portionsTaken} diambil',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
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

/// Seksi **Aktivitas mingguan** — baris judul di luar kartu (dengan panah
/// kiri/kanan + periode minggu), lalu kartu menit grup per hari.
///
/// Panah berpindah minggu pada minggu-minggu yang tersedia di
/// [KhatamGroupAnalytics.activityMinutesWeeks]. Minggu terkini jadi tampilan
/// awal; panah dinonaktifkan di kedua ujung.
class _WeeklyActivitySection extends StatefulWidget {
  final KhatamGroupAnalytics analytics;

  const _WeeklyActivitySection({required this.analytics});

  @override
  State<_WeeklyActivitySection> createState() => _WeeklyActivitySectionState();
}

class _WeeklyActivitySectionState extends State<_WeeklyActivitySection> {
  /// Indeks minggu yang dipilih; `-1` = minggu terkini (terakhir).
  int _weekIndex = -1;

  @override
  Widget build(BuildContext context) {
    final weeks = widget.analytics.activityMinutesWeeks;
    if (weeks.isEmpty) {
      // Tanpa data: tetap tampilkan judul seksi + kartu pesan jujur.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          _SectionTitle(title: 'Aktivitas mingguan'),
          SizedBox(height: QurafySpacing.space3),
          _EmptyWeeklyActivityCard(),
        ],
      );
    }

    final lastIndex = weeks.length - 1;
    final index = _weekIndex < 0 ? lastIndex : _weekIndex.clamp(0, lastIndex);
    final week = weeks[index];
    final canGoPrev = index > 0;
    final canGoNext = index < lastIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'Aktivitas mingguan',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _WeekArrow(
                icon: LucideIcons.chevronLeft,
                enabled: canGoPrev,
                tooltip: 'Minggu sebelumnya',
                onTap: () => setState(() => _weekIndex = index - 1),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  _formatWeekRange(week.start, week.days.last.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typography.caption.copyWith(
                    color: context.colors.faint,
                    fontSize: 10.5,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _WeekArrow(
                icon: LucideIcons.chevronRight,
                enabled: canGoNext,
                tooltip: 'Minggu berikutnya',
                onTap: () => setState(() => _weekIndex = index + 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        GroupWeeklyActivityCard(
          analytics: widget.analytics,
          weekIndex: index,
        ),
      ],
    );
  }
}

/// Rentang minggu singkat ala Indonesia: "7 – 13 Okt 2026" (bulan sama) atau
/// "28 Sep – 4 Okt 2026" (lintas bulan).
String _formatWeekRange(DateTime start, DateTime end) {
  if (start.month == end.month && start.year == end.year) {
    return '${start.day} – ${end.day} ${indoMonthShort(end.month)} ${end.year}';
  }
  return '${formatShortDate(start)} – ${formatShortDate(end)}';
}

/// Tombol panah kecil untuk navigasi minggu.
class _WeekArrow extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final String tooltip;
  final VoidCallback onTap;

  const _WeekArrow({
    required this.icon,
    required this.enabled,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: enabled ? onTap : null,
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.all(2.0),
          child: Icon(
            icon,
            size: 16.0,
            color: enabled ? colors.ink : colors.edgeSoft,
          ),
        ),
      ),
    );
  }
}

/// Kartu pesan jujur saat belum ada menit membaca tercatat.
class _EmptyWeeklyActivityCard extends StatelessWidget {
  const _EmptyWeeklyActivityCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Text(
        'Belum ada catatan menit membaca.',
        style: typography.caption.copyWith(
          color: colors.muted,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

/// Seksi **Konsistensi grup** — kalender satu bulan yang menandai hari-hari
/// grup punya bacaan, memakai ulang [QurafyConsistencyCalendar] personal.
///
/// Badge "X / Y Hari Tilawah" = hari aktif bulan itu ÷ hari yang sudah terjadi
/// (bulan berjalan baru sampai hari ini, agar tak terkesan buruk).
class _GroupConsistencySection extends StatelessWidget {
  final KhatamGroupAnalytics analytics;

  const _GroupConsistencySection({required this.analytics});

  @override
  Widget build(BuildContext context) {
    final weeks = GroupConsistencyCalendar.weeks(analytics);

    return QurafyConsistencyCalendar(
      monthTitle: GroupConsistencyCalendar.monthTitle(analytics),
      streakDays: GroupConsistencyCalendar.activeDaysInMonth(analytics),
      targetDays: GroupConsistencyCalendar.daysElapsed(analytics),
      weeks: weeks,
      // Grup tak punya mode jeda → legenda "Jeda" disembunyikan.
      showPausedLegend: false,
    );
  }
}

/// Judul bagian kecil, huruf kapital berspasi, dengan keterangan kanan opsional.
class _SectionTitle extends StatelessWidget {
  final String title;
  final String? hint;

  /// Widget kustom di ujung kanan (mis. navigasi panah + periode minggu).
  /// Bila diisi, [hint] diabaikan.
  final Widget? trailing;

  const _SectionTitle({required this.title, this.hint, this.trailing});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Cross axis `baseline` hanya aman untuk teks. Bila ada widget kustom
    // (panah), pakai `center` agar tak menimbulkan error baseline.
    final useBaseline = trailing == null;
    return Row(
      crossAxisAlignment: useBaseline
          ? CrossAxisAlignment.baseline
          : CrossAxisAlignment.center,
      textBaseline: useBaseline ? TextBaseline.alphabetic : null,
      children: [
        Flexible(
          child: Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontWeight: FontWeight.bold,
              fontSize: 10.0,
              letterSpacing: 0.8,
            ),
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Flexible(child: trailing!),
        ] else if (hint != null) ...[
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
