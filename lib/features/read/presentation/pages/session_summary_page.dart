import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/params/session_summary_params.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../share_card/presentation/widgets/share_card_data.dart';

/// Layar "sesi tilawah selesai".
///
/// Muncul setelah sesi baca tersimpan: satu banner ringkas, angka sesi, lalu
/// aksi membagikannya sebagai kartu. Angka di sini datang dari sesi yang baru
/// ditutup (durasi, halaman, posisi terakhir), bukan panggilan API baru.
class SessionSummaryPage extends StatelessWidget {
  final SessionSummaryParams params;

  const SessionSummaryPage({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space4,
            QurafySpacing.space6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroBanner(params: params, onClose: () => _close(context)),
              const SizedBox(height: QurafySpacing.space4),
              _StatsCard(params: params),
              const SizedBox(height: QurafySpacing.space6),
              QfButton(
                onPressed: () => _openShareCard(context),
                variant: QfButtonVariant.primary,
                size: QfButtonSize.lg,
                icon: LucideIcons.share2,
                label: 'Bagikan kartu',
                expand: true,
              ),
              const SizedBox(height: QurafySpacing.space3),
              QfButton(
                onPressed: () => _close(context),
                size: QfButtonSize.lg,
                label: 'Tutup',
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Layar ini menggantikan halaman mushaf, jadi menutupnya kembali ke layar
  /// di bawahnya — atau ke rencana kalau tumpukan tidak punya halaman lain.
  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRouter.planPath);
  }

  void _openShareCard(BuildContext context) {
    context.push(
      AppRouter.shareCardSessionPath,
      extra: ShareCardSessionData.fromSession(
        minutes: params.durationMinutes,
        pages: params.pagesRead,
        surahName: params.surahName,
        surahNameArabic: params.surahNameArabic,
        surahNumber: params.surahNumber,
        verseLabel: params.verseLabel,
        positionLabel: params.positionLabel,
        sessionRange: params.sessionRange,
        planName: params.planName,
        dayNumber: params.dayNumber,
        totalDays: params.totalDays,
        streakDays: params.streakDays,
      ),
    );
  }
}

/// Banner puncak — satu-satunya gradient di layar ini.
class _HeroBanner extends StatelessWidget {
  final SessionSummaryParams params;
  final VoidCallback onClose;

  const _HeroBanner({required this.params, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(QurafySpacing.space4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                  borderRadius: BorderRadius.circular(999.0),
                ),
                child: Text(
                  'Sesi tilawah',
                  style: typography.label.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onClose,
                child: Container(
                  padding: const EdgeInsets.all(6.0),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Icon(LucideIcons.x, color: colors.ink, size: 16.0),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Alhamdulillah',
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 24.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Sesi bacamu tersimpan. Lanjutkan kapan saja, atau bagikan '
            'ringkasannya sebagai kartu.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ringkasan angka sesi dalam satu card berisi tile tanpa bingkai (§7.8).
class _StatsCard extends StatelessWidget {
  final SessionSummaryParams params;

  const _StatsCard({required this.params});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfSurfaceCard(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: LucideIcons.clock,
                  label: 'Menit',
                  value: '${params.durationMinutes}',
                ),
              ),
              Expanded(
                child: _StatTile(
                  icon: LucideIcons.bookOpen,
                  label: 'Halaman',
                  value: '${params.pagesRead}',
                ),
              ),
              Expanded(
                child: _StatTile(
                  icon: LucideIcons.bookmark,
                  label: 'Juz',
                  value: '${params.juzNumber}',
                ),
              ),
              if (params.streakDays != null)
                Expanded(
                  child: _StatTile(
                    icon: LucideIcons.flame,
                    label: 'Streak',
                    value: '${params.streakDays}',
                  ),
                ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: QurafySpacing.space3),
          Row(
            children: [
              Icon(LucideIcons.checkCheck, color: colors.accent, size: 14.0),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  'Selesai ${DateFormat('d MMMM yyyy', 'id_ID').format(params.completedAt)}'
                  ' · sampai ${params.positionLabel}',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu metrik di dalam [_StatsCard].
class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: colors.faint, size: 16.0),
            const SizedBox(width: 4.0),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        Text(
          value,
          style: typography.body.copyWith(
            color: colors.ink,
            fontSize: 20.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
