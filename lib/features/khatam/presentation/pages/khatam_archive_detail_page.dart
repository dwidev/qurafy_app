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
import '../widgets/khatam_archive_day_card.dart';
import '../widgets/khatam_daily_chart.dart';
import '../widgets/khatam_archive_summary.dart';

class KhatamArchiveDetailPage extends StatelessWidget {
  const KhatamArchiveDetailPage({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<KhatamArchiveBloc>()..add(LoadKhatamArchiveDetailEvent(planId)),
      child: _KhatamArchiveDetailPageView(planId: planId),
    );
  }
}

class _KhatamArchiveDetailPageView extends StatelessWidget {
  const _KhatamArchiveDetailPageView({required this.planId});

  final String planId;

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
              QurafySpacing.space4,
              QurafySpacing.space3,
              QurafySpacing.space4,
              QurafySpacing.space8,
            ),
            children: [
              Text(
                archive.title,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 22.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: QurafySpacing.space1),
              Text(
                'Perjalanan khatam yang sudah tuntas.',
                style: typography.caption.copyWith(color: colors.muted),
              ),
              const SizedBox(height: QurafySpacing.space4),

              // Hero: angka besar + tiga angka pendukung, mengikuti bahasa
              // visual halaman Statistik.
              KhatamArchiveHeroCard(
                archive: archive,
                dateRange: '$startDate — $completedDate',
                primaryValue: '${archive.totalDays}',
                primaryUnit: 'hari',
                subtitle: 'Durasi perjalanan dari mulai sampai tuntas.',
              ),
              const SizedBox(height: QurafySpacing.space5),

              // Grafik harian sepanjang perjalanan: digeser mendatar, ketuk
              // batang untuk membuka sesi hari itu di bawah grafik.
              if (detail!.readingDays.isNotEmpty) ...[
                KhatamDailyChart(days: detail.readingDays),
                const SizedBox(height: QurafySpacing.space5),
              ],

              const KhatamSummarySectionLabel('Titik mulai'),
              const SizedBox(height: QurafySpacing.space2),
              KhatamStartPointCard(
                position: _formatPosition(archive.startPosition),
                source: archive.startSource,
                adjustmentCount: archive.adjustmentCount,
              ),
              if (archive.adjustmentCount == null) ...[
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  'Riwayat penyesuaian tidak tersedia untuk khatam lama.',
                  style: typography.caption.copyWith(color: colors.muted),
                ),
              ],
              const SizedBox(height: QurafySpacing.space5),

              KhatamSummarySectionLabel(
                'Riwayat bacaan',
                trailing: Text(
                  '${detail.readingDays.length} hari',
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 12.0,
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              if (detail.readingDays.isEmpty)
                Text(
                  'Belum ada riwayat bacaan yang tersedia.',
                  style: typography.caption.copyWith(color: colors.muted),
                )
              else
                for (
                  var index = 0;
                  index < detail.readingDays.length;
                  index++
                ) ...[
                  KhatamArchiveDayCard(day: detail.readingDays[index]),
                  if (index < detail.readingDays.length - 1)
                    const SizedBox(height: QurafySpacing.space2),
                ],
              const SizedBox(height: QurafySpacing.space6),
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
