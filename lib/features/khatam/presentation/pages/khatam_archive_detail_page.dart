import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../../core/widgets/qf_pro_feature_wrapper.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../quran/domain/entities/position.dart';
import '../bloc/khatam_archive/khatam_archive_bloc.dart';
import '../bloc/khatam_archive/khatam_archive_event.dart';
import '../bloc/khatam_archive/khatam_archive_state.dart';
import '../services/khatam_archive_file_service.dart';
import '../widgets/khatam_daily_chart.dart';
import '../../domain/entities/khatam_archive_totals.dart';
import '../widgets/khatam_archive_summary.dart';
import '../widgets/khatam_prayer_distribution_card.dart';

class KhatamArchiveDetailPage extends StatelessWidget {
  const KhatamArchiveDetailPage({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<KhatamArchiveBloc>()..add(LoadKhatamArchiveDetailEvent(planId)),
      child: const _KhatamArchiveDetailPageView(),
    );
  }
}

class _KhatamArchiveDetailPageView extends StatelessWidget {
  const _KhatamArchiveDetailPageView();

  Future<void> _shareSummary(
    BuildContext context,
    KhatamArchiveLoaded state,
  ) async {
    final summary = state.shareSummary;
    if (summary == null) return;
    final startDate = DateFormat(
      'd MMMM yyyy',
      'id_ID',
    ).format(summary.startDate);
    final completedDate = DateFormat(
      'd MMMM yyyy',
      'id_ID',
    ).format(summary.completedAt.toLocal());
    final hours = summary.totalReadingSeconds ~/ 3600;
    final minutes = (summary.totalReadingSeconds % 3600) ~/ 60;
    final text = [
      'Perjalanan khatam selesai',
      '$startDate — $completedDate',
      '${summary.totalDays} hari',
      '${summary.pagesRead} halaman dibaca',
      '${summary.startingSurah.name} sebagai titik mulai',
      'Waktu membaca: ${formatKhatamDuration(hours, minutes)}',
    ].join('\n');

    try {
      final result = await getIt<KhatamArchiveFileService>().shareSummary(text);
      if (!context.mounted) return;
      if (result.status == ShareResultStatus.success) {
        QfSnackBar.success(context, 'Ringkasan khatam dibagikan.');
      }
    } catch (_) {
      if (!context.mounted) return;
      QfSnackBar.error(context, 'Ringkasan belum dapat dibagikan.');
    } finally {
      if (context.mounted) {
        context.read<KhatamArchiveBloc>().add(
          const ClearKhatamArchiveActionEvent(),
        );
      }
    }
  }

  Future<void> _exportCsv(BuildContext context, List<int> bytes) async {
    try {
      final result = await getIt<KhatamArchiveFileService>().shareCsv(bytes);
      if (!context.mounted) return;
      if (result.status == ShareResultStatus.success) {
        QfSnackBar.success(context, 'File CSV dibagikan.');
      }
    } catch (_) {
      if (!context.mounted) return;
      QfSnackBar.error(context, 'File CSV belum dapat dibuka untuk dibagikan.');
    } finally {
      if (context.mounted) {
        context.read<KhatamArchiveBloc>().add(
          const ClearKhatamArchiveActionEvent(),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocConsumer<KhatamArchiveBloc, KhatamArchiveState>(
      listenWhen: (previous, current) {
        if (previous is! KhatamArchiveLoaded ||
            current is! KhatamArchiveLoaded) {
          return false;
        }
        return (previous.exportedCsv == null && current.exportedCsv != null) ||
            (previous.shareSummary == null && current.shareSummary != null) ||
            (previous.exportError == null && current.exportError != null) ||
            (previous.shareError == null && current.shareError != null) ||
            (!previous.exportProRequired && current.exportProRequired) ||
            (!previous.shareProRequired && current.shareProRequired);
      },
      listener: (context, state) {
        if (state is! KhatamArchiveLoaded) return;
        if (state.exportedCsv case final bytes?) _exportCsv(context, bytes);
        if (state.shareSummary != null) _shareSummary(context, state);
        if (state.exportProRequired || state.shareProRequired) {
          QfPaywallBottomSheet.show(context: context);
          context.read<KhatamArchiveBloc>().add(
            const ClearKhatamArchiveActionEvent(),
          );
          return;
        }
        if (state.exportError != null || state.shareError != null) {
          final error = state.exportError ?? state.shareError!;
          QfSnackBar.error(context, error);
          context.read<KhatamArchiveBloc>().add(
            const ClearKhatamArchiveActionEvent(),
          );
        }
      },
      builder: (context, state) {
        final loaded = state is KhatamArchiveLoaded ? state : null;
        final detail = loaded?.detail;
        final archive = detail?.archive;

        Widget body;
        if (loaded?.isLoadingDetail ?? state is KhatamArchiveLoading) {
          body = const _DetailLoadingView();
        } else if (loaded?.detailNotFound ?? false) {
          body = const _DetailMessageView(
            title: 'Arsip khatam tidak ditemukan',
            message: 'Arsip ini tidak tersedia. Kembali ke daftar untuk memuat ulang.',
          );
        } else if (loaded?.detailError != null && detail == null) {
          body = _DetailErrorView(
            message: loaded!.detailError!,
            onRetry: () => context.read<KhatamArchiveBloc>().add(
              const RetryKhatamArchiveDetailEvent(),
            ),
          );
        } else if (archive == null) {
          body = const _DetailLoadingView();
        } else {
          final startDate = DateFormat(
            'd MMMM yyyy',
            'id_ID',
          ).format(archive.startDate);
          final completedDate = DateFormat(
            'd MMMM yyyy',
            'id_ID',
          ).format(archive.completedAt.toLocal());
          body = ListView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space2,
              QurafySpacing.space5,
              QurafySpacing.space8,
            ),
            children: [
              // Judul besar + satu kalimat pengantar — pola yang sama dengan
              // halaman Habit Baru, tanpa blok hero terpisah.
              Text(
                archive.title,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 21.0,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'Perjalanan yang sudah tuntas.',
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),

              // Satu kartu ringkasan: tanggal, durasi, grid angka, dan titik
              // mulai. Dipisah jadi dua kartu membuat halaman terasa terpotong
              // padahal isinya satu cerita yang sama.
              KhatamArchiveHeroCard(
                archive: archive,
                dateRange: '$startDate — $completedDate',
                primaryValue: '${archive.totalDays}',
                primaryUnit: 'hari',
                startPositionLabel: _formatPosition(archive.startPosition),
                extraMetrics: _detailMetrics(detail?.totals),
              ),
              const SizedBox(height: QurafySpacing.space5),

              // Grafik harian sepanjang perjalanan: digeser mendatar, ketuk
              // batang untuk membuka sesi hari itu di bawah grafik.
              if (detail!.readingDays.isNotEmpty) ...[
                KhatamDailyChart(days: detail.readingDays),
                const SizedBox(height: QurafySpacing.space5),
              ],

              // Distribusi waktu per window sholat. Hanya muncul bila server
              // mengirim data bacaan yang bisa dibagi per window.
              if (detail.prayerDistribution.isNotEmpty) ...[
                KhatamPrayerDistributionCard(
                  windows: detail.prayerDistribution,
                  mostReadWindow: detail.totals?.mostReadWindow,
                ),
                const SizedBox(height: QurafySpacing.space5),
              ],

              // Rekap total agregat plan.
              if (detail.totals case final totals?) ...[
                KhatamTotalsCard(totals: totals),
                const SizedBox(height: QurafySpacing.space5),
              ],

              QfProFeatureWrapper(
                featureKey: FeatureKeys.archiveExport,
                showBadge: true,
                isLoading: loaded?.isExporting == true,
                child: QfButton(
                  onPressed: loaded?.isExporting == true
                      ? null
                      : () => context.read<KhatamArchiveBloc>().add(
                          const ExportKhatamArchivesEvent(),
                        ),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  expand: true,
                  icon: loaded?.isExporting == true
                      ? null
                      : LucideIcons.download,
                  label: loaded?.isExporting == true
                      ? null
                      : 'Ekspor seluruh riwayat CSV',
                  child: loaded?.isExporting == true
                      ? const SizedBox.square(
                          dimension: 18.0,
                          child: CircularProgressIndicator(strokeWidth: 2.0),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              QfProFeatureWrapper(
                featureKey: FeatureKeys.archiveShare,
                showBadge: true,
                isLoading: loaded?.isSharing == true,
                child: QfButton(
                  onPressed: loaded?.isSharing == true
                      ? null
                      : () => context.read<KhatamArchiveBloc>().add(
                          ShareKhatamArchiveEvent(archive.planId),
                        ),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  expand: true,
                  icon: loaded?.isSharing == true ? null : LucideIcons.share2,
                  label: loaded?.isSharing == true ? null : 'Bagikan ringkasan',
                  child: loaded?.isSharing == true
                      ? const SizedBox.square(
                          dimension: 18.0,
                          child: CircularProgressIndicator(strokeWidth: 2.0),
                        )
                      : null,
                ),
              ),
            ],
          );
        }

        return Scaffold(
          backgroundColor: colors.paper,
          appBar: AppBar(
            backgroundColor: colors.paper,
            title: Text(
              'Ringkasan khatam',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(child: body),
        );
      },
    );
  }
}

class _DetailLoadingView extends StatelessWidget {
  const _DetailLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      children: [
        for (var index = 0; index < 4; index++) ...[
          const _ArchiveSkeletonLine(height: 72.0),
          const SizedBox(height: QurafySpacing.space3),
        ],
      ],
    );
  }
}

class _ArchiveSkeletonLine extends StatelessWidget {
  const _ArchiveSkeletonLine({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
    );
  }
}

class _DetailErrorView extends StatelessWidget {
  const _DetailErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _DetailMessageView(
      title: 'Ringkasan belum dapat ditampilkan',
      message: message,
      action: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(LucideIcons.refreshCw, size: 16.0),
        label: const Text('Coba lagi'),
      ),
    );
  }
}

class _DetailMessageView extends StatelessWidget {
  const _DetailMessageView({
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 16.0,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              message,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: QurafySpacing.space3),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Metrik tambahan untuk kartu rincian. Rata-rata sesi sengaja ditaruh di
/// sini — bukan di "Rekap total" — karena ia menjelaskan ritme satu sesi,
/// bukan agregat plan.
List<KhatamSummaryMetric> _detailMetrics(KhatamArchiveTotals? totals) {
  if (totals == null) return const [];
  final metrics = <KhatamSummaryMetric>[];
  if (totals.avgSessionSeconds > 0) {
    metrics.add(
      KhatamSummaryMetric(
        icon: LucideIcons.timer,
        label: 'Rata-rata sesi',
        value: _formatSeconds(totals.avgSessionSeconds),
      ),
    );
  }
  return metrics;
}

/// Detik ke bentuk paling pendek yang tetap jujur.
String _formatSeconds(int totalSeconds) {
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  return formatKhatamDuration(hours, minutes);
}

String _formatPosition(Position position) {
  final segments = <String>[];
  if (position.page > 0) segments.add('Halaman ${position.page}');
  final surahNameId = position.surahNameId;
  final surahNameArabic = position.surahNameArabic;
  final surahNumber = position.surah;
  final verse = position.verse;
  if (surahNameId.isNotEmpty && verse > 0) {
    segments.add('$surahNameId:$verse');
  } else if (surahNumber > 0 && verse > 0) {
    segments.add('Surah $surahNumber:$verse');
  } else if (surahNameId.isNotEmpty) {
    segments.add(surahNameId);
  } else if (surahNameArabic.isNotEmpty) {
    segments.add(surahNameArabic);
  }
  if (position.juz > 0) segments.add('Juz ${position.juz}');
  return segments.join(' · ');
}
