import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

import 'home_card.dart';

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
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final hasPlanProgress = percent != null;

    return HomeCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Progres Rencana Khatam (bila ada data rencana) ────────────
          if (isLoading) ...[
            Text(
              'Khatam Quran personal',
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
            _buildReadingInfo(typography, colors),
            ..._buildStateNote(context, colors, typography),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: _buildAction(colors),
            ),
          ],
        ],
      ),
    );
  }

  bool get _isMuted => isLocked || isUpcoming || isPaused;

  String get _tag {
    if (tagText != null) return tagText!;
    if (isLocked) return 'Perlu penyesuaian';
    if (isPaused) return 'Sedang dijeda';
    if (isUpcoming) return 'Jadwal hari esok';
    return 'Target hari ini';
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
            'Khatam Quran personal',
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
                        planTitle ?? 'Target Khatam',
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
                  'Streak',
                  streak ?? '0 Hari',
                  colors,
                  typography,
                ),
                Container(width: 1, height: 14, color: colors.edgeSoft),
                _buildMicroStat(
                  'Sisa target',
                  sisaHari ?? '30 Hari',
                  colors,
                  typography,
                ),
                Container(width: 1, height: 14, color: colors.edgeSoft),
                _buildMicroStat(
                  'Target selesai',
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
  Widget _buildReadingInfo(QurafyTypography typography, QurafyColors colors) {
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
                rangeText ?? 'Al-Baqarah 1 → 10',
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
              _tag,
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
                'Hal $pageText',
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: colors.edgeSoft,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
            border: Border.all(color: colors.edge, width: 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.0),
                child: Icon(LucideIcons.lock, size: 15, color: colors.muted),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ada jadwal tilawah yang terlewat. Sesuaikan jadwal agar target '
                  'khatam tetap tercapai.',
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ];
    }
    if (isPaused) {
      return [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: colors.edgeSoft,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
            border: Border.all(color: colors.edge, width: 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.0),
                child: Icon(LucideIcons.pause, size: 15, color: colors.muted),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Perjalananmu dijeda. Bacaan tetap boleh kapan saja, dan tidak ada '
                  'yang hilang.',
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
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
                color: colors.accentSoft.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
                border: Border.all(
                  color: colors.accent.withValues(alpha: 0.15),
                  width: 1,
                ),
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
                          ? 'Sesi aktif: $sessionCount kali ($totalSessionMinutes mnt) • Terakhir: $lastReadDescription'
                          : 'Sesi aktif: $sessionCount kali ($totalSessionMinutes mnt)',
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
  Widget _buildAction(QurafyColors colors) {
    if (isLocked) {
      return _PrimaryButton(
        icon: LucideIcons.refreshCw,
        label: 'Sesuaikan Jadwal',
        onPressed: onRecoveryTap,
      );
    }
    if (isPaused) {
      return _PrimaryButton(
        icon: LucideIcons.circlePause,
        label: 'Lihat Jeda',
        onPressed: onPausedTap,
        backgroundColor: colors.paper,
        foregroundColor: colors.ink,
        borderSide: BorderSide(color: colors.edge),
      );
    }
    if (isCompleted) {
      return _QuietStrip(
        icon: LucideIcons.checkCircle2,
        title: 'Jadwal Hari Ini Selesai',
        iconColor: colors.accent,
        backgroundColor: colors.accentSoft,
        borderColor: colors.accent.withValues(alpha: 0.25),
        titleColor: colors.accent,
      );
    }
    if (isUpcoming) {
      return _QuietStrip(
        icon: LucideIcons.calendarClock,
        title: 'Jadwal Bacaan Hari Esok',
        iconColor: colors.muted,
        backgroundColor: colors.edgeSoft,
        borderColor: colors.edge,
        titleColor: colors.ink,
      );
    }

    return _PrimaryButton(
      icon: LucideIcons.bookOpen,
      label: sessionCount > 0 ? 'Lanjutkan Membaca' : 'Mulai Membaca',
      onPressed: onTap,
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
