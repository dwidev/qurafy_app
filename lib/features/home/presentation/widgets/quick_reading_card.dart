import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import 'home_card.dart';
import 'home_card_error.dart';

/// Kartu **TODAY** — target tilawah hari ini di puncak dashboard Home.
///
/// Menggunakan [HomeCard] agar menyatu harmonis dengan seluruh kartu dashboard:
/// 1. Baris status: penanda hari/keadaan di kiri, estimasi waktu di kanan.
/// 2. Fokus: rentang ayat Latin dan nama surah Arab seimbang dan elegan.
/// 3. Sesi aktif / keadaan: strip tipis hanya jika ada riwayat sesi atau jeda.
/// 4. Aksi utama: tombol baca hijau bersih atau strip tenang saat selesai/esok.
class QuickReadingCard extends StatelessWidget {
  final VoidCallback? onTap;
  final VoidCallback? onViewSessions;
  final VoidCallback? onRecoveryTap;
  final VoidCallback? onPausedTap;
  final String? tagText;
  final String? rangeText;
  final String? pageText;
  final String? juzText;
  final String? timeText;
  final String? arabicText;
  final int sessionCount;
  final int totalSessionMinutes;
  final String? lastReadDescription;
  final bool isCompleted;
  final bool isUpcoming;
  final bool isLocked;
  final bool isPaused;

  /// Nama target / rencana khatam (misal 'Target Khatam').
  final String? planTitle;

  /// Persentase progres khatam (0–100).
  final int? percent;

  /// Hari ke-berapa dari total durasi rencana.
  final int? currentDay;
  final int? totalDays;

  /// Streak hari berturut-turut membaca (misal '5 Hari').
  final String? streak;

  /// Sisa hari target (misal '18 Hari').
  final String? sisaHari;

  /// Tanggal target selesai (misal '4 Nov').
  final String? targetKhatam;

  /// Callback ketika bagian progres rencana diketuk.
  final VoidCallback? onPlanTap;

  /// Data plan/jadwal masih dimuat — tampilkan kerangka **di dalam** kartu,
  /// bukan kerangka kartu penuh. Wadah, judul bagian, dan tata letaknya tetap
  /// tampil supaya tidak ada lompatan saat data tiba.
  final bool isLoading;

  /// Pesan gagal memuat plan/jadwal; menampilkan tombol coba lagi.
  final String? errorMessage;
  final VoidCallback? onRetry;

  const QuickReadingCard({
    super.key,
    this.onTap,
    this.onViewSessions,
    this.onRecoveryTap,
    this.onPausedTap,
    this.tagText,
    this.rangeText,
    this.pageText,
    this.juzText,
    this.timeText,
    this.arabicText,
    this.sessionCount = 0,
    this.totalSessionMinutes = 0,
    this.lastReadDescription,
    this.isCompleted = false,
    this.isUpcoming = false,
    this.isLocked = false,
    this.isPaused = false,
    this.planTitle,
    this.percent,
    this.currentDay,
    this.totalDays,
    this.streak,
    this.sisaHari,
    this.targetKhatam,
    this.onPlanTap,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasPlanProgress = percent != null;

    if (errorMessage != null) {
      return HomeCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.homePersonalKhatamLabel,
              style: typography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
            const SizedBox(height: 5),
            HomeCardError(message: errorMessage!, onRetry: onRetry),
          ],
        ),
      );
    }

    return HomeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Progres Rencana Khatam (bila ada data rencana) ────────────
          if (isLoading) ...[
            Text(
              context.l10n.homePersonalKhatamLabel,
              style: typography.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
            const SizedBox(height: 5),
            const QfShimmer(child: _PlanProgressSkeleton()),
            const SizedBox(height: 16),
            Divider(height: 1, thickness: 1, color: colors.edgeSoft),
            const SizedBox(height: 16),
          ] else if (hasPlanProgress) ...[
            _buildPlanProgress(context, colors, typography),
            const SizedBox(height: 16),
            Divider(height: 1, thickness: 1, color: colors.edgeSoft),
            const SizedBox(height: 16),
          ],

          // ── 2. Target Bacaan Hari Ini ──────────────────────────────────
          if (isLoading) ...[
            const QfShimmer(child: _ReadingInfoSkeleton()),
          ] else ...[
            _buildReadingInfo(context, typography, colors),
            ..._buildStateNote(context, colors, typography),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: _buildAction(context, colors),
            ),
          ],
        ],
      ),
    );
  }

  bool get _isMuted => isLocked || isUpcoming || isPaused;

  String _tag(BuildContext context) {
    if (tagText != null) return tagText!;
    final l10n = context.l10n;
    if (isLocked) return l10n.homeScheduleNeedsAdjustment;
    if (isPaused) return l10n.homeSchedulePaused;
    if (isUpcoming) return l10n.homeStatusTomorrowSchedule;
    return l10n.homeStatusTodayTarget;
  }

  // ── Progres Rencana Khatam: Judul tegas & bilah progres jelas ─────────────
  Widget _buildPlanProgress(
    BuildContext context,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    final progressVal = ((percent ?? 0) / 100.0).clamp(0.0, 1.0);

    return InkWell(
      onTap: onPlanTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.homePersonalKhatamLabel,
            style: typography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        planTitle ?? context.l10n.homeDefaultPlanTitle,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                          fontSize: 14.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onPlanTap != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 14,
                        color: colors.muted,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: typography.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Bilah progres konsisten 6.0px (design system §7.6) dengan gradasi hijau
          QfProgressBar(value: progressVal, height: 6.0),

          // Baris 3 metrik mikro
          if (streak != null || sisaHari != null || targetKhatam != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                _buildMicroStat(
                  context.l10n.homeStatStreak,
                  streak ?? context.l10n.homeDaysCount(0),
                  colors,
                  typography,
                ),
                Container(width: 1, height: 14, color: colors.edgeSoft),
                _buildMicroStat(
                  context.l10n.homeStatRemaining,
                  sisaHari ?? context.l10n.homeDaysCount(30),
                  colors,
                  typography,
                ),
                Container(width: 1, height: 14, color: colors.edgeSoft),
                _buildMicroStat(
                  context.l10n.homeStatTargetDate,
                  targetKhatam ?? '',
                  colors,
                  typography,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMicroStat(
    String label,
    String value,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.0,
                fontWeight: FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: typography.caption.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.ink,
                fontSize: 11.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ── Bacaan Hari Ini: Ayat & metadata terpadu dalam satu baris ringkas ─────
  Widget _buildReadingInfo(
    BuildContext context,
    QurafyTypography typography,
    QurafyColors colors,
  ) {
    final hasJuz = juzText != null && juzText!.isNotEmpty;
    final hasPage = pageText != null && pageText!.isNotEmpty;
    final hasTime = timeText != null && timeText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                rangeText ?? context.l10n.homeScheduleRangeFallback,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                  height: 1.25,
                ),
              ),
            ),
            if (arabicText != null && arabicText!.isNotEmpty) ...[
              const SizedBox(width: 10),
              Text(
                arabicText!,
                textDirection: TextDirection.rtl,
                style: typography.arabic.copyWith(
                  color: colors.accent,
                  fontSize: 20.0,
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          runSpacing: 3,
          children: [
            Text(
              _tag(context),
              style: typography.caption.copyWith(
                color: _isMuted ? colors.muted : colors.accent,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (hasJuz) ...[
              _buildBullet(colors),
              Text(
                juzText!,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
            if (hasPage) ...[
              _buildBullet(colors),
              Text(
                context.l10n.homePageShort(pageText!),
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
            if (hasTime) ...[
              _buildBullet(colors),
              Text(
                timeText!,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBullet(QurafyColors colors) {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(color: colors.edge, shape: BoxShape.circle),
    );
  }

  // ── Catatan keadaan: sesi aktif / jeda / perlu penyesuaian ────────────────
  List<Widget> _buildStateNote(
    BuildContext context,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    if (isLocked) {
      return [
        const SizedBox(height: 12),
        _StateSurface(
          icon: LucideIcons.lock,
          text: context.l10n.homeMissedScheduleNotice,
          colors: colors,
          typography: typography,
        ),
      ];
    }
    if (isPaused) {
      return [
        const SizedBox(height: 12),
        _StateSurface(
          icon: LucideIcons.pause,
          text: context.l10n.homePausedNotice,
          colors: colors,
          typography: typography,
        ),
      ];
    }
    if (sessionCount > 0) {
      return [
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onViewSessions,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: kQfSoftSurfaceGradient(colors),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.bookmarkCheck,
                    size: 13,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      lastReadDescription != null
                          ? context.l10n.homeActiveSessionsWithLast(
                              sessionCount,
                              totalSessionMinutes,
                              lastReadDescription!,
                            )
                          : context.l10n.homeActiveSessions(
                              sessionCount,
                              totalSessionMinutes,
                            ),
                      style: typography.caption.copyWith(
                        color: colors.body,
                        fontSize: 11.0,
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(LucideIcons.chevronRight, size: 12, color: colors.muted),
                ],
              ),
            ),
          ),
        ),
      ];
    }
    return const [];
  }

  // ── Aksi: tombol utama atau strip tenang ──────────────────────────────────
  Widget _buildAction(BuildContext context, QurafyColors colors) {
    if (isLocked) {
      return _PrimaryButton(
        icon: LucideIcons.refreshCw,
        label: context.l10n.homeAdjustScheduleCta,
        onPressed: onRecoveryTap,
      );
    }
    if (isPaused) {
      return _PrimaryButton(
        icon: LucideIcons.circlePause,
        label: context.l10n.homeViewPauseCta,
        onPressed: onPausedTap,
        backgroundColor: colors.paper,
        foregroundColor: colors.ink,
        borderSide: BorderSide(color: colors.edge),
      );
    }
    if (isCompleted) {
      return _QuietStrip(
        icon: LucideIcons.checkCircle2,
        title: context.l10n.homeTodayScheduleDone,
        iconColor: colors.accent,
        backgroundColor: colors.accentSoft,
        borderColor: colors.accent.withValues(alpha: 0.25),
        titleColor: colors.accent,
      );
    }
    if (isUpcoming) {
      return _QuietStrip(
        icon: LucideIcons.calendarClock,
        title: context.l10n.homeTomorrowScheduleTitle,
        iconColor: colors.muted,
        backgroundColor: colors.edgeSoft,
        borderColor: colors.edge,
        titleColor: colors.ink,
      );
    }

    return _PrimaryButton(
      icon: LucideIcons.bookOpen,
      label: sessionCount > 0
          ? context.l10n.homeContinueReading
          : context.l10n.homeStartReading,
      onPressed: onTap,
    );
  }
}

/// Latar lembut untuk catatan informasi di kartu ini.
///
/// Gradasi `edgeSoft` 70% di kiri-atas memudar ke `surface` di kanan-bawah,
/// sama persis dengan kartu template di halaman Buat Habit. Dipakai bersama
/// oleh strip sesi, catatan terkunci, dan catatan jeda supaya ketiganya terbaca
/// sebagai satu bahan yang sama — bukan tiga kotak abu yang masing-masing punya
/// garis tepi sendiri.
///
/// Tanpa border: yang memisahkan elemen dari kartu adalah nada gradasinya,
/// bukan garis. Kartu ini sudah punya bilah progres dan tombol sebagai penanda
/// yang cukup; menambah bingkai hanya membuatnya terasa berlapis.
///
/// Sengaja **tidak** dipakai elemen aksi (tombol dan [_QuietStrip]): gradient di
/// sini menandai "ini informasi", sedangkan aksi tetap memakai warna solid agar
/// batas antara keduanya jelas.
LinearGradient kQfSoftSurfaceGradient(QurafyColors colors) {
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [colors.edgeSoft.withValues(alpha: 0.70), colors.surface],
  );
}

/// Catatan keadaan yang menjelaskan mengapa aksi utama tidak tersedia.
///
/// Dipakai untuk jadwal terkunci dan jadwal yang dijeda. Keduanya bukan ajakan
/// bertindak, jadi nadanya tenang: latar bergradasi lembut, ikon `muted`, teks
/// `body` — bukan blok hijau yang justru terlihat seperti tawaran.
class _StateSurface extends StatelessWidget {
  final IconData icon;
  final String text;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _StateSurface({
    required this.icon,
    required this.text,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: kQfSoftSurfaceGradient(colors),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.0),
            child: Icon(icon, size: 15, color: colors.muted),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol aksi: ringkas, berada di pojok kanan bawah, tanpa border/teks tebal berlebihan.
class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final BorderSide? borderSide;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.borderSide,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Default (tanpa backgroundColor) = aksi utama gelap bergradasi elegant.
    final isDark = backgroundColor == null;
    final bg = backgroundColor ?? colors.ink;
    final fg = foregroundColor ?? colors.paper;

    final button = ElevatedButton(
      onPressed: onPressed,
      clipBehavior: Clip.antiAlias,
      style: ElevatedButton.styleFrom(
        backgroundColor: isDark ? Colors.transparent : bg,
        foregroundColor: fg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          side: borderSide ?? BorderSide.none,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: typography.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );

    if (!isDark) {
      return SizedBox(height: 32, child: button);
    }

    return SizedBox(
      height: 32,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: kQfDarkGradient,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
          border: Border.all(color: colors.planSurfaceBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: button,
      ),
    );
  }
}

/// Strip tenang untuk keadaan selesai atau belum waktunya (hari esok).
///
/// Ini elemen aksi, bukan card info — jadi ia sengaja tidak memakai
/// [kQfSoftSurfaceGradient]. Gradient hanya dipakai catatan informasi (terkunci,
/// dijeda, sesi aktif); strip di sini tetap berupa pill berwarna solid dengan
/// garis tepi tipis.
class _QuietStrip extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final Color titleColor;

  const _QuietStrip({
    required this.icon,
    required this.title,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
        border: Border.all(color: borderColor, width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: iconColor),
          const SizedBox(width: 5),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: titleColor,
              fontWeight: FontWeight.w500,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka blok progres rencana di dalam kartu.
///
/// Meniru susunan [_buildPlanProgress]: label bagian, judul + persen, bilah,
/// lalu tiga metrik mikro — sehingga tata letak tidak bergeser saat data tiba.
/// Label "Khatam Quran personal" tetap tampil karena itu teks statis, bukan
/// data dari server.
class _PlanProgressSkeleton extends StatelessWidget {
  const _PlanProgressSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: QfSkeleton(width: 160, height: 14.5)),
            SizedBox(width: 8),
            QfSkeleton(width: 34, height: 14.5),
          ],
        ),
        SizedBox(height: 8),
        QfSkeleton(
          width: double.infinity,
          height: 6.0,
          borderRadius: QurafySpacing.radiusPill,
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _MicroStatSkeleton()),
            SizedBox(width: 1),
            Expanded(child: _MicroStatSkeleton()),
            SizedBox(width: 1),
            Expanded(child: _MicroStatSkeleton()),
          ],
        ),
      ],
    );
  }
}

/// Kerangka satu metrik mikro (label + nilai) di baris tiga stat.
class _MicroStatSkeleton extends StatelessWidget {
  const _MicroStatSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QfSkeleton(width: 42, height: 10),
          SizedBox(height: 4),
          QfSkeleton(width: 56, height: 11.5),
        ],
      ),
    );
  }
}

/// Kerangka blok "target bacaan hari ini" di dalam kartu.
///
/// Meniru [_buildReadingInfo] + baris aksi: rentang ayat, baris tag kecil,
/// lalu tombol di kanan bawah.
class _ReadingInfoSkeleton extends StatelessWidget {
  const _ReadingInfoSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: QfSkeleton(width: 200, height: 14.5)),
            SizedBox(width: 10),
            QfSkeleton(width: 64, height: 20, borderRadius: 6),
          ],
        ),
        SizedBox(height: 6),
        QfSkeleton(width: 160, height: 11.5),
        SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: QfSkeleton(width: 132, height: 32, borderRadius: 100),
        ),
      ],
    );
  }
}
