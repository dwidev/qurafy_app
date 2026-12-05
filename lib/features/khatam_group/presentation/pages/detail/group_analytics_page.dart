import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../../core/widgets/period_navigator_header.dart';

import '../../../../analytics/presentation/widgets/analytics_section_card.dart';
import '../../../../analytics/presentation/widgets/qurafy_consistency_calendar.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_analytics.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/entities/weekly_activity_group.dart';
import '../../bloc/analytics/group_analytics_bloc.dart';
import '../../utils/group_consistency_calendar.dart';
import '../../l10n/khatam_group_labels.dart';
import '../../widgets/group_analytics_skeleton.dart';
import '../../widgets/group_prayer_time_card.dart';
import '../../widgets/group_weekly_activity_card.dart';
import '../../../../../core/errors/error_category.dart';
import '../../../../../core/widgets/qf_error_view.dart';

/// Layar **Analitik grup** — perjalanan kolektif sebuah grup Khatam Bareng.
///
/// Aturan yang dijaga ketat di sini (lihat `docs/khatam-group-ui.md` §2):
///  - **Tanpa peringkat.** Tidak ada urutan "siapa paling rajin", tidak ada
///    daftar penunggak. Kontribusi anggota ditampilkan setara.
///  - **Consent menentukan angka selama grup berjalan.** Anggota tanpa consent
///    tidak menampilkan angka apa pun — hanya "Tersembunyi". Setelah grup
///    berakhir, semua progres dibuka karena datanya historis dan read-only.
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

  /// Grup sudah berakhir (`completed`/`archived`): progres semua anggota
  /// dibuka, termasuk yang menyembunyikan progresnya.
  final bool revealProgress;

  /// Tanggal mulai & target grup, dioper lewat rute. Dipakai membatasi
  /// navigasi bulan kalender ke rentang perjalanan grup.
  final DateTime? startDate;
  final DateTime? targetDate;

  const GroupAnalyticsPage({
    super.key,
    required this.groupId,
    this.groupName,
    this.mode,
    this.memberCount,
    this.viewerIsHost = false,
    this.revealProgress = false,
    this.startDate,
    this.targetDate,
  });

  @override
  Widget build(BuildContext context) {
    // Fetch pertama langsung meminta bulan yang benar: bulan berjalan, atau
    // bulan targetDate bila grup sudah selesai (tidak perlu request kedua).
    final now = DateTime.now();
    var initialMonth = now.month;
    var initialYear = now.year;
    final target = targetDate;
    if (target != null) {
      final targetMonth = DateTime(target.year, target.month);
      if (targetMonth.isBefore(DateTime(now.year, now.month))) {
        initialMonth = target.month;
        initialYear = target.year;
      }
    }

    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupAnalyticsBloc>(param1: groupId)
            ..add(LoadGroupAnalytics(month: initialMonth, year: initialYear)),
      child: _GroupAnalyticsView(
        groupId: groupId,
        groupName: groupName,
        mode: mode,
        memberCount: memberCount,
        // Anak-anak hanya mengenal `viewerIsHost`; grup berakhir diperlakukan
        // setara host untuk urusan visibilitas.
        viewerIsHost: viewerIsHost || revealProgress,
        startDate: startDate,
        targetDate: targetDate,
      ),
    );
  }
}

class _GroupAnalyticsView extends StatelessWidget {
  final String groupId;
  final String? groupName;
  final String? mode;
  final int? memberCount;
  final bool viewerIsHost;
  final DateTime? startDate;
  final DateTime? targetDate;

  const _GroupAnalyticsView({
    required this.groupId,
    required this.groupName,
    required this.mode,
    required this.memberCount,
    required this.viewerIsHost,
    this.startDate,
    this.targetDate,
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
          context.l10n.khatamGroupAnalyticsTitle,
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

          if (analytics == null) {
            // Gagal tanpa data sebelumnya: sebelumnya keadaan ini menampilkan
            // skeleton **selamanya** karena `error` tak pernah dibaca. Sekarang
            // ada pesan + tombol coba lagi.
            if (analyticsState.error != null && !analyticsState.isLoading) {
              return _AnalyticsError(
                category: errorCategoryFromCode(analyticsState.errorCode),
                onRetry: () => context.read<GroupAnalyticsBloc>().add(
                  const LoadGroupAnalytics(),
                ),
              );
            }
            return const GroupAnalyticsSkeleton();
          }

          return RefreshIndicator(
            onRefresh: () async {
              final bloc = context.read<GroupAnalyticsBloc>();
              // Event `RefreshGroupAnalytics` sudah ada sejak lama tetapi tak
              // pernah dipancarkan dari UI — tidak ada cara menyegarkan
              // analitik selain keluar-masuk halaman.
              bloc.add(const RefreshGroupAnalytics());
              await bloc.stream.firstWhere(
                (s) =>
                    !s.isLoading && !s.isCalendarLoading && !s.isWeeklyLoading,
              );
            },
            child: _AnalyticsBody(
              groupId: groupId,
              groupName: groupName,
              mode: mode,
              memberCount: memberCount,
              viewerIsHost: viewerIsHost,
              analytics: analytics,
              isCalendarLoading: analyticsState.isCalendarLoading,
              isWeeklyLoading: analyticsState.isWeeklyLoading,
              startDate: startDate,
              targetDate: targetDate,
            ),
          );
        },
      ),
    );
  }
}

/// Keadaan gagal muat tanpa data: satu pesan jujur + tombol coba lagi.
class _AnalyticsError extends StatelessWidget {
  const _AnalyticsError({required this.category, required this.onRetry});

  final ErrorCategory category;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return QfErrorView(category: category, onRetry: onRetry);
  }
}

class _AnalyticsBody extends StatelessWidget {
  final String groupId;
  final String? groupName;
  final String? mode;
  final int? memberCount;
  final bool viewerIsHost;
  final KhatamGroupAnalytics analytics;

  /// Sedang memuat ulang kalender konsistensi (ganti bulan) — hanya kartu
  /// kalendernya yang menampilkan indikator, bukan seluruh halaman.
  final bool isCalendarLoading;

  /// Sedang memuat ulang kartu aktivitas mingguan (ganti pekan).
  final bool isWeeklyLoading;

  /// Rentang perjalanan grup untuk batas navigasi bulan kalender.
  final DateTime? startDate;
  final DateTime? targetDate;

  const _AnalyticsBody({
    required this.groupId,
    required this.groupName,
    required this.mode,
    required this.memberCount,
    required this.viewerIsHost,
    required this.analytics,
    required this.isCalendarLoading,
    required this.isWeeklyLoading,
    this.startDate,
    this.targetDate,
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
          groupName ?? context.l10n.khatamGroupGroupKhatam,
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
              text: KhatamGroupMode.fromWire(mode).localizedLabel(context.l10n),
              icon: LucideIcons.usersRound,
            ),
            _MetaChip(
              text: context.l10n.khatamGroupDaysCount(
                analytics.progress.length,
              ),
              icon: LucideIcons.calendarDays,
            ),
            if (memberCount != null && memberCount! > 0)
              _MetaChip(
                text: context.l10n.khatamGroupMemberCount(memberCount!),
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
          title: context.l10n.khatamGroupGroupProgress,
          hint:
              '${khatamGroupShortDate(context.l10n, analytics.rangeStart)} – '
              '${khatamGroupShortDate(context.l10n, analytics.rangeEnd)}',
        ),
        const SizedBox(height: QurafySpacing.space3),
        _ProgressChart(analytics: analytics),

        const SizedBox(height: QurafySpacing.space5),

        // ── SEBARAN PORSI: di mana porsi berada + maknanya ─────────────
        _SectionTitle(title: context.l10n.khatamGroupPortionDistribution),
        const SizedBox(height: QurafySpacing.space3),
        _SlotBreakdown(breakdown: analytics.slots),

        const SizedBox(height: QurafySpacing.space5),

        // ── AKTIVITAS MINGGUAN: menit membaca grup per hari ────────────
        _WeeklyActivitySection(
          analytics: analytics,
          isWeeklyLoading: isWeeklyLoading,
          startDate: startDate,
          targetDate: targetDate,
        ),

        const SizedBox(height: QurafySpacing.space5),

        // ── WAKTU TILAWAH: jam sesi baca grup menurut waktu sholat ─────
        _SectionTitle(title: context.l10n.khatamGroupReadingTime),
        const SizedBox(height: QurafySpacing.space3),
        GroupPrayerTimeCard(distribution: analytics.prayerDistribution),

        const SizedBox(height: QurafySpacing.space5),

        // ── KONSISTENSI: kalender hari aktif grup (satu bulan) ─────────
        // Judul seksi kini ikut ke **dalam** kartu (lihat `heading` pada
        // `QurafyConsistencyCalendar`), supaya judul, panah bulan, grid, dan
        // ringkasan menit terbaca sebagai satu kartu — bukan tiga blok yang
        // mengambang di atas dan di bawah kartu.
        _GroupConsistencySection(
          analytics: analytics,
          isCalendarLoading: isCalendarLoading,
          startDate: startDate,
          targetDate: targetDate,
        ),

        const SizedBox(height: QurafySpacing.space5),

        // ── ANGGOTA: satu kartu per orang (bacaan + porsi) ────────────
        if (analytics.memberDetails.isNotEmpty) ...[
          _SectionTitle(title: context.l10n.khatamGroupMembers),
          const SizedBox(height: 4.0),
          Text(
            context.l10n.khatamGroupMembersHint,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          _MemberList(
            groupId: groupId,
            details: analytics.memberDetails,
            contributions: analytics.contributions,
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
/// Angka pertama dulu "ayat dibaca bersama". Diganti menjadi **menit dibaca
/// bersama**: total ayat mushaf tetap 6.236, jadi angka ayat tak pernah benar-
/// benar menerangkan usaha grup — sementara menit melakukannya, dan sejalan
/// dengan kartu "menit dibaca bersama" di halaman ini.
///
/// Tiap angka tetap menyebut cakupannya ("menit dibaca bersama", "porsi
/// tuntas"), dan kalimat utama menyebut subjek dengan gamblang ("Grup sudah
/// menuntaskan X%"), agar angka kolektif tak disalahpahami sebagai milik satu
/// orang.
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
                context.l10n.khatamGroupSummary,
                style: typography.caption.copyWith(
                  color: onDarkFaint,
                  fontWeight: FontWeight.w500,
                  fontSize: 12.0,
                ),
              ),
              const Spacer(),
              _HeroDeltaPill(delta: delta, up: up),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          // ── Kalimat kesimpulan: subjek disebut jelas ("Grup ...") ──────
          Text(
            _headline(context.l10n, analytics),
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
                    context.l10n.khatamGroupGroupProgress,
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
                  icon: LucideIcons.clock,
                  value: _totalMinutes(analytics),
                  unit: context.l10n.khatamGroupUnitMinutes,
                  label: context.l10n.khatamGroupReadTogether,
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.checkCheck,
                  value: '${analytics.slots.done}',
                  unit: context.l10n.khatamGroupUnitPortions,
                  label: context.l10n.khatamGroupDoneShort,
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.usersRound,
                  value: '${analytics.contributions.length}',
                  unit: context.l10n.khatamGroupUnitPeople,
                  label: context.l10n.khatamGroupInvolved,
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
                  unit: context.l10n.khatamGroupUnitDays,
                  label: context.l10n.khatamGroupCurrentStreak,
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.trophy,
                  value: '${analytics.longestStreak}',
                  unit: context.l10n.khatamGroupUnitDays,
                  label: context.l10n.khatamGroupLongest,
                  valueColor: onDark,
                  labelColor: onDarkSoft,
                ),
              ),
              _HeroDivider(),
              Expanded(
                child: _HeroStat(
                  icon: LucideIcons.activity,
                  value: analytics.averagePortionsPerDay.toStringAsFixed(1),
                  unit: context.l10n.khatamGroupUnitPortions,
                  label: context.l10n.khatamGroupAvgPerDay,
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
  static String _headline(AppLocalizations l10n, KhatamGroupAnalytics a) {
    if (a.progress.isEmpty) {
      return l10n.khatamGroupJourneyEmpty;
    }
    final since = khatamGroupShortDate(l10n, a.progress.first.date);
    if (a.activeDayCount <= 1) {
      return l10n.khatamGroupJourneyStarted(since);
    }
    final delta = a.deltaPercent;
    if (delta <= 0) {
      return l10n.khatamGroupJourneyCompletion(a.latestPercent, since);
    }
    return l10n.khatamGroupJourneyRise(delta, since, a.latestPercent);
  }

  /// Total menit baca kolektif sepanjang rentang analitik, siap tampil.
  ///
  /// Diambil dari `prayerDistribution.total.minutes` (dikirim server, §3.20.14)
  /// — **bukan** dihitung sendiri dari `totalSeconds`, supaya konsisten dengan
  /// kartu "Durasi baca" dan bar aktivitas mingguan (server memakai
  /// `timeutil.SecondsToMinutes` untuk ketiganya). Ini menggantikan hitungan
  /// "ayat dibaca bersama": total ayat mushaf selalu 6.236, jadi angka ayat tak
  /// pernah benar-benar menggambarkan seberapa banyak grup berusaha. Menit
  /// mengukur usaha itu. Nilai besar diringkas ([_compact]) agar muat satu baris
  /// — grup yang rajin bisa menembus ribuan menit.
  static String _totalMinutes(KhatamGroupAnalytics a) =>
      _compact(a.prayerDistribution.total.minutes);

  /// Ringkas angka besar (mis. 1.240 → "1,2rb") agar muat di satu baris.
  static String _compact(int n) {
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(1)}k';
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

  /// Titik hanya ditebalkan bila tanggalnya benar-benar hari ini.
  static bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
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

    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space4,
        QurafySpacing.space3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Kalimat pembacaan: jawab pertanyaannya lebih dulu, grafik
          //    hanya mendukung. Bila belum ada data, ajak dengan tenang.
          Text(
            isEmpty
                ? context.l10n.khatamGroupNoProgress
                : context.l10n.khatamGroupGroupCompletedPercent(
                    analytics.latestPercent,
                  ),
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!isEmpty) ...[
            const SizedBox(height: 2.0),
            Text(
              _readingSubtitle(context.l10n, analytics),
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
                                      isToday: _isToday(points[i].date),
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
                  Text(
                    khatamGroupShortDate(context.l10n, points.first.date),
                    style: legendStyle,
                  ),
                  const Spacer(),
                  // Titik terakhir belum tentu hari ini (grup selesai memakai
                  // targetDate), jadi label memakai rangeEnd dari server.
                  Text(
                    khatamGroupShortDate(context.l10n, analytics.rangeEnd),
                    style: legendStyle,
                  ),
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
                  label: context.l10n.khatamGroupCumulativeProgress,
                  style: legendStyle,
                ),
                if (hasDaily)
                  _LegendEntry(
                    swatch: _LegendSwatch.line(colors.accent),
                    label: context.l10n.khatamGroupDailyCompletion,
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
  static String _readingSubtitle(
    AppLocalizations l10n,
    KhatamGroupAnalytics a,
  ) {
    final delta = a.deltaPercent;
    final since = khatamGroupShortDate(l10n, a.progress.first.date);
    if (a.activeDayCount <= 1) {
      return l10n.khatamGroupStartedOn(since);
    }
    if (delta <= 0) {
      return l10n.khatamGroupRecordedSince(since);
    }
    return l10n.khatamGroupRiseSince(delta, since);
  }
}

/// Keadaan kosong panel kemajuan — tenang, tanpa grafik kosong yang
/// membingungkan.
class _EmptyProgress extends StatelessWidget {
  final QurafyColors colors;
  final QurafyTypography typography;

  const _EmptyProgress({required this.colors, required this.typography});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.khatamGroupProgressEmpty,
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
    final bright = colors.accent;
    final deep = isDark ? colors.chart : colors.accentDeep;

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
    double yOf(int percent) => cy(percent).clamp(inset, size.height - inset);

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
  static String _slotMeaning(
    AppLocalizations l10n,
    KhatamSlotBreakdown b,
    int total,
  ) {
    if (total == 0) return '';
    final pct = (b.done * 100 / total).round();
    if (b.done == total) {
      return l10n.khatamGroupAllPortionsDone;
    }
    final remaining = total - b.done;
    if (b.taken > 0) {
      return l10n.khatamGroupBreakdownRunning(pct, b.taken, remaining);
    }
    return l10n.khatamGroupBreakdownWaiting(pct, remaining);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final total = breakdown.total;

    final segments = <_LegendItem>[
      _LegendItem(
        context.l10n.khatamGroupRelayStatusDone,
        breakdown.done,
        colors.accent,
      ),
      _LegendItem(
        context.l10n.khatamGroupStatusRunning,
        breakdown.taken,
        colors.accent.withValues(alpha: 0.55),
      ),
      _LegendItem(
        context.l10n.khatamGroupStatusOpen,
        breakdown.open,
        colors.accent.withValues(alpha: 0.22),
      ),
      _LegendItem(
        context.l10n.khatamGroupRelayStatusScheduled,
        breakdown.scheduled,
        colors.edge,
      ),
      _LegendItem(
        context.l10n.khatamGroupRelayStatusMissed,
        breakdown.missed,
        colors.faint,
      ),
    ];

    return QfSurfaceCard(
      radius: 20.0,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: total == 0
          ? Text(
              context.l10n.khatamGroupNoScheduledPortions,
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
                      context.l10n.khatamGroupOfTotalDone(total),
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
                  _slotMeaning(context.l10n, breakdown, total),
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

/// Daftar **Anggota** — satu kartu per orang, menggabungkan:
///  - ringkasan porsi (`.portionsDone` dari `contributions`, setara, tanpa
///    peringkat), dan
///  - rincian bacaan (dari `memberDetails`, bisa dibuka).
///
/// Sebelumnya dua seksi terpisah ("Bacaan per anggota" & "Ringkasan kontribusi")
/// mengulang informasi anggota yang sama; di sini keduanya disatukan per orang
/// supaya tak perlu menggulir dua kali untuk memahami satu anggota.
///
/// [contributions] dipetakan lewat **id anggota** dan angkanya dipakai sebagai
/// sumber utama porsi. Daftar mengikuti `memberDetails` (roster resmi); anggota
/// yang hanya ada di `contributions` **tidak** dirender, jadi keduanya memang
/// bisa berbeda — bukan klaim "tak ada orang yang hilang" seperti dokumen lama.
class _MemberList extends StatelessWidget {
  final String groupId;
  final List<KhatamMemberDetail> details;
  final List<KhatamMemberContribution> contributions;
  final bool viewerIsHost;

  const _MemberList({
    required this.groupId,
    required this.details,
    required this.contributions,
    required this.viewerIsHost,
  });

  @override
  Widget build(BuildContext context) {
    // Peta kontribusi by-member untuk digabungkan ke kartu detail.
    final byId = {for (final c in contributions) c.member.id: c};

    return Column(
      children: [
        for (var i = 0; i < details.length; i++) ...[
          _MemberCard(
            groupId: groupId,
            detail: details[i],
            contribution: byId[details[i].member.id],
            viewerIsHost: viewerIsHost,
          ),
          // Pemisah berbasis indeks, bukan `detail != details.last`: dua
          // anggota bernilai sama tak boleh membuat baris pemisah hilang.
          if (i < details.length - 1)
            const SizedBox(height: QurafySpacing.space3),
        ],
      ],
    );
  }
}

/// Kartu satu anggota: kepala (avatar, nama, ringkas) → bar porsi. Mengetuk
/// kartu membuka layar **rincian bacaan** anggota itu (§3.20.14). Anggota tanpa
/// consent → tanpa angka, tanpa daftar.
class _MemberCard extends StatelessWidget {
  final String groupId;
  final KhatamMemberDetail detail;

  /// Kontribusi anggota ini (porsi). `null` bila tak ada di daftar kontribusi.
  final KhatamMemberContribution? contribution;

  /// `true` bila penonton host — membuka gerbang consent.
  final bool viewerIsHost;

  const _MemberCard({
    required this.groupId,
    required this.detail,
    required this.contribution,
    this.viewerIsHost = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final member = detail.member;
    final isMe = member.isMe;
    final hidden = detail.isHidden(viewerIsHost: viewerIsHost);

    // Satu kali hitung, dipakai nama, subtitle, dan baris porsi.
    final progress = member.visibleProgress(viewerIsHost: viewerIsHost);
    final portionsDone = contribution?.portionsDone ?? detail.portionsDone;
    final portionsTaken = contribution?.portionsTaken ?? detail.portionsTaken;

    // Kartu anggota memakai shell yang sama dengan kartu lain di halaman ini
    // (radius 20, border rambut, bayangan tipis dari design system) — bukan
    // `BoxDecoration` yang ditulis ulang dengan radius 12 dan bayangan sendiri,
    // yang membuat daftar anggota terbaca sebagai keluarga kartu berbeda.
    return AnalyticsSectionCard(
      onTap: () => _openDetail(context),
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                            isMe ? context.l10n.khatamGroupYou : member.name,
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
                        // Anggota yang sudah diundang tapi belum
                        // menerima undangan tak lagi tampak sama dengan
                        // anggota aktif — sebelumnya tak bisa dibedakan.
                        if (member.isPending) ...[
                          const SizedBox(width: 6.0),
                          const _PendingTag(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      _subtitle(context, detail, progress: progress),
                      style: typography.caption.copyWith(
                        color: hidden ? colors.faint : colors.muted,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              if (hidden)
                Icon(LucideIcons.eyeOff, size: 16.0, color: colors.faint)
              else ...[
                // Progres pribadi anggota (§3.20.14 `progressPercent`) —
                // dulu di-parse lalu dibuang; kini jadi angka penegas
                // sebelum chevron.
                if (progress != null)
                  Text(
                    '$progress%',
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                const SizedBox(width: 2.0),
                Icon(LucideIcons.chevronRight, size: 18.0, color: colors.faint),
              ],
            ],
          ),
          // ── Bar porsi (bila ada) — bagian kontribusi anggota ──
          if (!hidden && portionsDone > 0) ...[
            const SizedBox(height: QurafySpacing.space3),
            _PortionBar(done: portionsDone, total: portionsTaken),
            const SizedBox(height: 5.0),
            Text(
              context.l10n.khatamGroupPortionsDoneTaken(
                portionsDone,
                portionsTaken,
              ),
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openDetail(BuildContext context) {
    final name = Uri.encodeComponent(detail.member.name);
    context.push(
      '${AppRouter.khatamGroupDetailPath}/$groupId/'
      '${AppRouter.khatamGroupAnalyticsSegment}/member/${detail.member.id}'
      '?host=${viewerIsHost ? 1 : 0}&name=$name',
    );
  }

  /// Baris ringkas di bawah nama.
  ///
  /// Angka porsi diambil dari jumlah porsi yang benar-benar tuntas atas
  /// **jumlah bacaan yang dipegang**, bukan atas `readings.length` seperti
  /// sebelumnya — pembagi lama membandingkan dua kuantitas berbeda sehingga
  /// muncul "5/9 porsi tuntas" untuk anggota yang hanya memegang 5 porsi.
  String _subtitle(
    BuildContext context,
    KhatamMemberDetail detail, {
    required int? progress,
  }) {
    if (detail.isHidden(viewerIsHost: viewerIsHost)) {
      return context.l10n.khatamGroupProgressHidden;
    }
    if (detail.readings.isEmpty) {
      return context.l10n.khatamGroupNoReadings;
    }

    final held = detail.portionsDone + detail.portionsTaken;
    final portions = held > 0
        ? context.l10n.khatamGroupPortionsOfDone(detail.portionsDone, held)
        : context.l10n.khatamGroupPortionsDone(detail.portionsDone);
    return context.l10n.khatamGroupPortionsVerses(portions, detail.versesRead);
  }
}

/// Bilah porsi tipis: bagian anggota ini dari porsi yang dipegangnya.
/// Saat semua porsi tuntas, bilahnya penuh — bukan persentase dari total
/// porsi seluruh grup (yang tak pernah penuh untuk anggota mana pun).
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

/// Avatar anggota: foto profil bila ada, inisial bila tidak. Anggota tersembunyi
/// → ikon mata, bukan inisial.
///
/// `member.image` (§3.20.0) sudah lama di-parse tetapi tak pernah dipakai —
/// selalu inisial, padahal sebagian besar anggota punya foto. Foto dimuat
/// dengan penjaga: bila URL gagal, inisial tetap tampil, jadi kartu tak pernah
/// kosong karena jaringan.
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

    const size = 36.0;
    final imageUrl = member.image;
    // Decode di ukuran tampil × DPR: foto asli bisa ribuan piksel.
    final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(1, 1200);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isMe ? colors.accentSoft : colors.edgeSoft,
        shape: BoxShape.circle,
      ),
      child: hidden
          ? Icon(LucideIcons.eyeOff, size: 14.0, color: colors.faint)
          : (imageUrl == null || imageUrl.isEmpty)
          ? _initials(colors, typography)
          : Image(
              image: ResizeImage(
                NetworkImage(imageUrl),
                width: cacheSize,
                height: cacheSize,
                policy: ResizeImagePolicy.fit,
              ),
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Jangan tampilkan apa pun selama memuat — inisial di belakang
              // lebih tenang daripada kotak abu-abu berkedip.
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : _initials(colors, typography),
              errorBuilder: (_, _, _) => _initials(colors, typography),
            ),
    );
  }

  Widget _initials(dynamic colors, dynamic typography) {
    return Text(
      member.initials,
      style: typography.caption.copyWith(
        color: isMe ? colors.accent : colors.muted,
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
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
        context.l10n.khatamGroupHost,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.w500,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

/// Penanda "Menunggu" untuk anggota yang belum menerima undangan.
///
/// Memakai `membershipStatus` (§3.20.0) yang selama ini di-parse tapi tak
/// pernah dirender, sehingga anggota `pending` tak bisa dibedakan dari anggota
/// aktif — padahal angka kontribusinya pasti kosong dan itu membingungkan.
class _PendingTag extends StatelessWidget {
  const _PendingTag();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Text(
        context.l10n.khatamGroupMemberPending,
        style: typography.caption.copyWith(
          color: colors.faint,
          fontWeight: FontWeight.w500,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

/// Seksi **Aktivitas mingguan** — judul seksi, navigator pekan, lalu kartu
/// menit grup per hari.
///
/// Satu pekan per permintaan (§3.20.14 `WeeklyActivityGroup`). Panah kiri/
/// kanan meminta pekan lain lewat `weekStart`, dibatasi dari Senin startDate
/// sampai Senin pekan ini atau Senin targetDate. Label selalu dari
/// [KhatamWeeklyActivityGroup.weekRange] milik payload server.
///
/// Mengetuk sebuah bar menyebut **tanggal lengkapnya** di bawah judul. Bar
/// hanya berlabel satu huruf hari (`S`, `S`, `R`…), sehingga tanpa ini pekan
/// mana pun terbaca sama dan `bars[].date` dari server tak berguna.
class _WeeklyActivitySection extends StatefulWidget {
  final KhatamGroupAnalytics analytics;
  final bool isWeeklyLoading;
  final DateTime? startDate;
  final DateTime? targetDate;

  const _WeeklyActivitySection({
    required this.analytics,
    required this.isWeeklyLoading,
    this.startDate,
    this.targetDate,
  });

  @override
  State<_WeeklyActivitySection> createState() => _WeeklyActivitySectionState();
}

class _WeeklyActivitySectionState extends State<_WeeklyActivitySection> {
  /// Indeks bar yang dipilih pengguna, `null` bila belum ada.
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final activity = widget.analytics.weeklyActivity;

    // Tanpa data: tetap tampilkan judul seksi + kartu pesan jujur.
    if (activity == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: context.l10n.khatamGroupWeeklyActivity),
          const SizedBox(height: QurafySpacing.space3),
          GroupWeeklyActivityCard.emptyState(context),
        ],
      );
    }

    final bars = activity.bars;
    // Pertahankan pilihan hanya selama indeksnya masih valid.
    final selected = (_selectedIndex != null && _selectedIndex! < bars.length)
        ? _selectedIndex
        : null;

    final navigator = _buildNavigator(context, bars);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: context.l10n.khatamGroupWeeklyActivity),
        if (navigator != null) ...[
          const SizedBox(height: QurafySpacing.space1),
          navigator,
        ],
        const SizedBox(height: QurafySpacing.space3),
        GroupWeeklyActivityCard(
          activity: activity,
          selectedIndex: selected,
          onBarTap: (i) => setState(
            // Ketuk bar yang sama sekali lagi untuk melepas pilihan.
            () => _selectedIndex = selected == i ? null : i,
          ),
        ),
        if (selected != null) ...[
          const SizedBox(height: 6.0),
          Row(
            children: [
              Icon(
                LucideIcons.calendarDays,
                size: 12.0,
                color: context.colors.faint,
              ),
              const SizedBox(width: 5.0),
              Expanded(
                child: Text(
                  context.l10n.khatamGroupWeeklyActivityDetail(
                    GroupWeeklyActivityCard.dateLabelOf(
                      context,
                      bars[selected],
                    ),
                    bars[selected].duration.minutes,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typography.caption.copyWith(
                    color: context.colors.muted,
                    fontSize: 11.0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Senin dari sebuah tanggal — acuan minggu Senin–Minggu.
  static DateTime _mondayOf(DateTime date) => DateTime(
    date.year,
    date.month,
    date.day,
  ).subtract(Duration(days: date.weekday - 1));

  /// Navigator pekan: mundur sampai Senin startDate, maju sampai Senin pekan
  /// ini atau Senin targetDate. Label memakai `weekRange` dari server, jadi
  /// tidak ada label optimistis.
  Widget? _buildNavigator(BuildContext context, List<KhatamWeeklyBar> bars) {
    if (bars.isEmpty) return null;

    final l10n = context.l10n;
    final selected = _mondayOf(bars.first.date);

    // Rentang grup: dari parameter rute, atau fallback ke rangeStart/rangeEnd
    // analitik kalau rute lama tidak mengirimnya. Server selalu mengirim
    // keduanya, jadi panah tidak pernah mati karena parameter hilang.
    final rangeStart = widget.startDate ?? widget.analytics.rangeStart;
    final rangeEnd = widget.targetDate ?? widget.analytics.rangeEnd;

    final nowMonday = _mondayOf(DateTime.now());
    final endMonday = _mondayOf(rangeEnd);
    final upper = endMonday.isBefore(nowMonday) ? endMonday : nowMonday;

    var lower = _mondayOf(rangeStart);
    if (lower.isAfter(upper)) lower = upper;

    final atLower = !selected.isAfter(lower);
    final atUpper = !selected.isBefore(upper);

    void changeWeek(int deltaDays) {
      context.read<GroupAnalyticsBloc>().add(
        ChangeAnalyticsWeek(selected.add(Duration(days: deltaDays))),
      );
    }

    return PeriodNavigatorHeader(
      label: widget.analytics.weeklyActivity?.weekRange ?? '',
      previousTooltip: l10n.khatamGroupPrevWeek,
      nextTooltip: l10n.khatamGroupNextWeek,
      isNextDisabled: widget.isWeeklyLoading || atUpper,
      onPrevious: atLower ? null : () => changeWeek(-7),
      onNext: atUpper ? null : () => changeWeek(7),
    );
  }
}

/// Seksi **Konsistensi grup** — kalender satu bulan yang menandai hari-hari
/// grup punya bacaan, memakai ulang [QurafyConsistencyCalendar] personal.
///
/// Bila server mengirim `calendar` (§3.20.14), kalender dirender dari data
/// server + navigasi bulan (`?month=&year=`); bila belum (`null`), jatuh ke
/// kalender turunan dari `progress` (payload lama).
///
/// Badge "X / Y Hari Tilawah" = hari aktif bulan itu ÷ hari yang sudah terjadi
/// (bulan berjalan baru sampai hari ini, agar tak terkesan buruk).
class _GroupConsistencySection extends StatelessWidget {
  final KhatamGroupAnalytics analytics;
  final bool isCalendarLoading;
  final DateTime? startDate;
  final DateTime? targetDate;

  const _GroupConsistencySection({
    required this.analytics,
    required this.isCalendarLoading,
    this.startDate,
    this.targetDate,
  });

  @override
  Widget build(BuildContext context) {
    final calendar = analytics.calendar;

    if (calendar == null) {
      // Fallback payload lama: kalender diturunkan dari `progress`/`readings`.
      return QurafyConsistencyCalendar(
        monthTitle: GroupConsistencyCalendar.monthTitle(
          context.l10n,
          analytics,
        ),
        streakDays: GroupConsistencyCalendar.activeDaysInMonth(analytics),
        targetDays: GroupConsistencyCalendar.daysElapsed(analytics),
        weeks: GroupConsistencyCalendar.weeks(analytics),
        showPausedLegend: false,
      );
    }

    return _ServerCalendarSection(
      calendar: calendar,
      isLoading: isCalendarLoading,
      startDate: startDate,
      targetDate: targetDate,
    );
  }
}

/// Kalender bulanan dari data server (`calendar` §3.20.14) + navigasi bulan.
///
/// Panah kiri/kanan memuat ulang analitik untuk bulan tetangga lewat
/// `ChangeAnalyticsMonth`; angka total menit & hari aktif diambil dari payload.
class _ServerCalendarSection extends StatefulWidget {
  final KhatamGroupCalendar calendar;

  /// Sedang memuat bulan tetangga — indikator kecil ditampilkan di area
  /// kalender saja, tanpa me-reload seluruh halaman.
  final bool isLoading;

  /// Awal & akhir perjalanan grup. Bila ada, panah bulan dibatasi ke rentang
  /// bulan [startDate]..min(bulan berjalan, [targetDate]).
  final DateTime? startDate;
  final DateTime? targetDate;

  const _ServerCalendarSection({
    required this.calendar,
    required this.isLoading,
    this.startDate,
    this.targetDate,
  });

  @override
  State<_ServerCalendarSection> createState() => _ServerCalendarSectionState();
}

class _ServerCalendarSectionState extends State<_ServerCalendarSection> {
  /// Bulan yang sedang dipilih/ditampilkan (1–12) — state **lokal** supaya
  /// label bulan langsung bergeser setiap tap, tanpa menunggu respons server.
  /// Berbeda dari [widget.calendar] yang baru berubah setelah request selesai.
  late int _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    // Bulan awal ikut dijepit ke rentang grup (clamp lokal, tanpa request).
    final bounded = _boundedMonth(widget.calendar.month, widget.calendar.year);
    _month = bounded.$1;
    _year = bounded.$2;
  }

  @override
  void didUpdateWidget(covariant _ServerCalendarSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sinkronkan ke bulan terbaru dari server begitu payload baru tiba
    // (identitas objek berubah). Abaikan perubahan lain (mis. isLoading).
    if (oldWidget.calendar != widget.calendar) {
      final bounded = _boundedMonth(
        widget.calendar.month,
        widget.calendar.year,
      );
      _month = bounded.$1;
      _year = bounded.$2;
    }
  }

  /// Bulan paling awal yang boleh dilihat: bulan `startDate`, bila ada.
  DateTime? get _lowerMonth {
    final start = widget.startDate;
    return start == null ? null : DateTime(start.year, start.month);
  }

  /// Bulan paling akhir: bulan berjalan, atau bulan `targetDate` bila lebih
  /// awal (grup yang sudah selesai tidak bisa digeser ke masa depan).
  DateTime get _upperMonth {
    final now = DateTime.now();
    var upper = DateTime(now.year, now.month);
    final target = widget.targetDate;
    if (target != null) {
      final targetMonth = DateTime(target.year, target.month);
      if (targetMonth.isBefore(upper)) upper = targetMonth;
    }
    return upper;
  }

  /// Jaga bulan tetap di dalam rentang walau panah ditekan cepat berkali-kali.
  (int, int) _boundedMonth(int month, int year) {
    var value = DateTime(year, month);
    final upper = _upperMonth;
    final lower = _lowerMonth;
    if (value.isAfter(upper)) value = upper;
    if (lower != null && value.isBefore(lower)) value = lower;
    return (value.month, value.year);
  }

  /// Geser label bulan lokal seketika (tanpa request) — dipanggil saat panah
  /// ditekan, sebelum debounce selesai.
  void _applyMonth(int month, int year) {
    final bounded = _boundedMonth(month, year);
    setState(() {
      _month = bounded.$1;
      _year = bounded.$2;
    });
  }

  /// Minta bulan [month]/[year] ke server — dipanggil oleh [PeriodNavigatorHeader]
  /// setelah debounce (hanya tap terakhir yang menembak API).
  void _requestMonth(int month, int year) {
    final bounded = _boundedMonth(month, year);
    context.read<GroupAnalyticsBloc>().add(
      ChangeAnalyticsMonth(month: bounded.$1, year: bounded.$2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calendar = widget.calendar;

    final weeks = GroupConsistencyCalendar.weeksFromServer(calendar);

    // Batas atas = bulan berjalan; tak boleh maju ke masa depan.
    final selected = DateTime(_year, _month);
    final lower = _lowerMonth;
    final upper = _upperMonth;
    final atLower = lower != null && !selected.isAfter(lower);
    final atUpper = !selected.isBefore(upper);

    // Label bulan memakai `monthLabel` dari server (§3.20.14) — sebelumnya
    // dibuang lalu dibangun ulang di klien dari nama bulan Indonesia, sehingga
    // dua sumber kebenaran bisa berbeda.
    //
    // Tapi selama bulan yang dipilih masih menunggu server, `calendar` masih
    // milik bulan **sebelumnya** — memakai labelnya akan membuat panah terasa
    // tak merespons (label tak bergeser). Karena itu penanda tugas: selama
    // `isLoading`, label dibangun dari `_month`/`_year` lokal yang sudah
    // bergeser seketika di `_applyMonth`.
    final serverMonth = calendar.month;
    final serverYear = calendar.year;
    final labelIsForSelectedMonth =
        serverMonth == _month && serverYear == _year;

    final monthLabel = labelIsForSelectedMonth && calendar.monthLabel.isNotEmpty
        ? calendar.monthLabel
        : khatamGroupMonthName(context.l10n, DateTime(_year, _month));

    final prev = _shiftMonth(_month, _year, -1);
    final next = _shiftMonth(_month, _year, 1);

    return QurafyConsistencyCalendar(
      // Judul, navigasi bulan, dan ringkasan menit semuanya masuk ke dalam
      // kartu — satu seksi, satu permukaan.
      heading: _SectionTitle(title: context.l10n.khatamGroupConsistency),
      periodNavigator: PeriodNavigatorHeader(
        label: monthLabel,
        previousTooltip: context.l10n.khatamGroupPrevMonth,
        nextTooltip: context.l10n.khatamGroupNextMonth,
        isNextDisabled: widget.isLoading || atUpper,
        // Panah kiri nonaktif di bulan startDate; kanan di bulan berjalan
        // atau targetDate, mana yang lebih awal.
        onPreviousTap: atLower ? null : () => _applyMonth(prev.$1, prev.$2),
        onPrevious: atLower ? null : () => _requestMonth(prev.$1, prev.$2),
        onNextTap: atUpper ? null : () => _applyMonth(next.$1, next.$2),
        onNext: atUpper ? null : () => _requestMonth(next.$1, next.$2),
      ),
      monthTitle: monthLabel,
      streakDays: calendar.activeDays,
      targetDays: GroupConsistencyCalendar.daysElapsedFor(_month, _year),
      weeks: weeks,
      // Grup tak punya mode jeda...
      showPausedLegend: false,
      // ...tapi punya status "sebagian" (ada tilawah, target harian belum
      // tercapai) yang sebelumnya muncul di grid tanpa penjelasan.
      showPartialLegend: true,
      // Saat memuat bulan lain, tanggalnya dikosongkan lalu memudar masuk —
      // bukan bar tipis di atas kartu. Kartu tak berubah tinggi dan panah
      // tetap bisa ditekan (kedua arah), jadi pengguna tidak tertahan
      // menunggu. `isLoading` berlaku sama untuk panah kiri maupun kanan.
      isLoading: widget.isLoading,
      // Ringkasan menit & hari aktif (dari server) sebagai kaki kartu, bukan
      // teks lepas di bawahnya.
      footer: _CalendarSummaryFooter(
        minutes: calendar.totalDuration.minutes,
        activeDays: calendar.activeDays,
      ),
    );
  }

  /// Geser [month]/[year] sebesar [delta] bulan (boleh negatif).
  ///
  /// Diserahkan ke `DateTime`, yang sudah menormalkan bulan di luar 1–12 —
  /// bukan tiga `while` yang menghitung ulang aturan kalender sendiri.
  (int, int) _shiftMonth(int month, int year, int delta) {
    final shifted = DateTime(year, month + delta);
    return (shifted.month, shifted.year);
  }
}

/// Kaki kartu kalender: total menit baca dan jumlah hari aktif bulan itu.
///
/// Dua angka ini sebelumnya menempel sebagai satu baris teks lepas di bawah
/// kartu (`"690 menit · 11 hari aktif"`), sehingga terbaca seperti keterangan
/// halaman. Di dalam kartu keduanya diberi label sendiri agar tak perlu
/// ditebak — dan angkanya memakai figur tabular supaya tidak "bergoyang" saat
/// berpindah bulan.
class _CalendarSummaryFooter extends StatelessWidget {
  final int minutes;
  final int activeDays;

  const _CalendarSummaryFooter({
    required this.minutes,
    required this.activeDays,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Expanded(
          child: _footerStat(
            context,
            '$minutes',
            context.l10n.khatamGroupMinutesRead(minutes),
          ),
        ),
        Container(width: 1, height: 26, color: colors.edgeSoft),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: _footerStat(
              context,
              '$activeDays',
              context.l10n.khatamGroupActiveDaysLabel,
            ),
          ),
        ),
      ],
    );
  }

  Widget _footerStat(BuildContext context, String value, String label) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 14.0,
            letterSpacing: -0.1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

/// Judul bagian di halaman analitik grup, dengan keterangan kanan opsional.
///
/// Memakai [QfSectionLabel] — satu bentuk label seksi untuk seluruh app
/// (sentence case, `muted`, w500). Sebelumnya kelas ini menulis sendiri huruf
/// kapital berspasi 0.8 dengan bobot bold, yang membuat tiap judul bagian
/// berteriak melebihi angka di bawahnya.
///
/// Jalur `trailing` (widget kustom) sudah dihapus: satu-satunya pemakainya
/// menulis ulang gaya `hint` dengan ukuran huruf berbeda, sehingga label
/// rentang tanggal dan rentang pekan tampil tidak seragam di halaman yang sama.
class _SectionTitle extends StatelessWidget {
  final String title;
  final String? hint;

  const _SectionTitle({required this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSectionLabel(
      title,
      trailing: hint == null
          ? null
          : Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.0,
              ),
            ),
    );
  }
}
