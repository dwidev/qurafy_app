import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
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
import '../../../../core/errors/error_category.dart';
import '../../../../core/widgets/qf_error_view.dart';

class KhatamArchiveDetailPage extends StatelessWidget {
  const KhatamArchiveDetailPage({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<KhatamArchiveBloc>()
        ..add(
          LoadKhatamArchiveDetailEvent(
            planId,
            language: context.read<LocaleCubit>().state.code,
          ),
        ),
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
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final startDate = DateFormat(
      'd MMMM yyyy',
      locale,
    ).format(summary.startDate);
    final completedDate = DateFormat(
      'd MMMM yyyy',
      locale,
    ).format(summary.completedAt.toLocal());
    final readingLabel = formatReadingDurationVerboseLocalized(
      context,
      summary.totalReading,
    );
    final text = [
      l10n.khatamArchiveShareHeadline,
      '$startDate — $completedDate',
      l10n.khatamDaysCount(summary.totalDays),
      l10n.khatamArchiveSharePagesRead(summary.pagesRead),
      l10n.khatamArchiveShareStartSurah(summary.startingSurah.name),
      l10n.khatamArchiveShareReadingTime(readingLabel),
    ].join('\n');

    try {
      final result = await getIt<KhatamArchiveFileService>().shareSummary(
        text,
        title: l10n.khatamDefaultJourneyTitle,
      );
      if (!context.mounted) return;
      if (result.status == ShareResultStatus.success) {
        QfSnackBar.success(context, l10n.khatamArchiveShareSuccess);
      }
    } catch (_) {
      if (!context.mounted) return;
      QfSnackBar.error(context, l10n.khatamArchiveShareError);
    } finally {
      if (context.mounted) {
        context.read<KhatamArchiveBloc>().add(
          const ClearKhatamArchiveActionEvent(),
        );
      }
    }
  }

  Future<void> _exportCsv(BuildContext context, List<int> bytes) async {
    final l10n = context.l10n;
    try {
      final result = await getIt<KhatamArchiveFileService>().shareCsv(
        bytes,
        title: l10n.khatamArchiveShareCsvTitle,
      );
      if (!context.mounted) return;
      if (result.status == ShareResultStatus.success) {
        QfSnackBar.success(context, l10n.khatamArchiveCsvShareSuccess);
      }
    } catch (_) {
      if (!context.mounted) return;
      QfSnackBar.error(context, l10n.khatamArchiveCsvShareError);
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
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();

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
          body = _DetailMessageView(
            title: l10n.khatamArchiveNotFoundTitle,
            message: l10n.khatamArchiveNotFoundMessage,
          );
        } else if (loaded?.detailError != null && detail == null) {
          body = _DetailErrorView(
            onRetry: () => context.read<KhatamArchiveBloc>().add(
              const RetryKhatamArchiveDetailEvent(),
            ),
          );
        } else if (archive == null) {
          body = const _DetailLoadingView();
        } else {
          final startDate = DateFormat(
            'd MMMM yyyy',
            locale,
          ).format(archive.startDate);
          final completedDate = DateFormat(
            'd MMMM yyyy',
            locale,
          ).format(archive.completedAt.toLocal());
          body = ListView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space5,
              QurafySpacing.space2,
              QurafySpacing.space5,
              QurafySpacing.space8,
            ),
            children: [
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
                l10n.khatamArchiveDetailSubtitle,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),

              KhatamArchiveHeroCard(
                archive: archive,
                dateRange: '$startDate — $completedDate',
                primaryValue: '${archive.totalDays}',
                primaryUnit: l10n.khatamUnitDays,
                startPositionLabel: _formatPosition(
                  context,
                  archive.startPosition,
                ),
                extraMetrics: _detailMetrics(context, detail?.totals),
              ),
              const SizedBox(height: QurafySpacing.space5),

              if (detail!.readingDays.isNotEmpty) ...[
                KhatamDailyChart(days: detail.readingDays),
                const SizedBox(height: QurafySpacing.space5),
              ],

              if (detail.prayerDistribution.isNotEmpty) ...[
                KhatamPrayerDistributionCard(
                  windows: detail.prayerDistribution,
                  mostReadWindow: detail.totals?.mostReadWindow,
                ),
                const SizedBox(height: QurafySpacing.space5),
              ],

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
                          ExportKhatamArchivesEvent(
                            language: context.read<LocaleCubit>().state.code,
                          ),
                        ),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  expand: true,
                  icon: loaded?.isExporting == true
                      ? null
                      : LucideIcons.download,
                  label: loaded?.isExporting == true
                      ? null
                      : l10n.khatamArchiveExportCsv,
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
                          ShareKhatamArchiveEvent(
                            archive.planId,
                            language: context.read<LocaleCubit>().state.code,
                          ),
                        ),
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  expand: true,
                  icon: loaded?.isSharing == true ? null : LucideIcons.share2,
                  label: loaded?.isSharing == true
                      ? null
                      : l10n.khatamArchiveShareSummary,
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
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            title: Text(
              l10n.khatamArchiveDetailTitle,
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
  const _DetailErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return QfErrorView(category: errorCategoryFromCode(null), onRetry: onRetry);
  }
}

class _DetailMessageView extends StatelessWidget {
  const _DetailMessageView({required this.title, required this.message});

  final String title;
  final String message;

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
          ],
        ),
      ),
    );
  }
}

/// Metrik tambahan untuk kartu rincian. Rata-rata sesi sengaja ditaruh di
/// sini — bukan di "Rekap total" — karena ia menjelaskan ritme satu sesi,
/// bukan agregat plan.
List<KhatamSummaryMetric> _detailMetrics(
  BuildContext context,
  KhatamArchiveTotals? totals,
) {
  if (totals == null) return const [];
  final metrics = <KhatamSummaryMetric>[];
  if (totals.avgSession.isNotEmpty) {
    metrics.add(
      KhatamSummaryMetric(
        icon: LucideIcons.timer,
        label: context.l10n.khatamArchiveAvgSession,
        value: formatReadingDurationVerboseLocalized(
          context,
          totals.avgSession,
        ),
      ),
    );
  }
  return metrics;
}

String _formatPosition(BuildContext context, Position position) {
  final l10n = context.l10n;
  final segments = <String>[];
  if (position.page > 0) segments.add(l10n.khatamPageNumber(position.page));
  final surahNameId = position.surahNameId;
  final surahNameArabic = position.surahNameArabic;
  final surahNumber = position.surah;
  final verse = position.verse;
  if (surahNameId.isNotEmpty && verse > 0) {
    segments.add('$surahNameId:$verse');
  } else if (surahNumber > 0 && verse > 0) {
    segments.add(l10n.khatamSurahVerseNumber(surahNumber, verse));
  } else if (surahNameId.isNotEmpty) {
    segments.add(surahNameId);
  } else if (surahNameArabic.isNotEmpty) {
    segments.add(surahNameArabic);
  }
  if (position.juz > 0) segments.add(l10n.khatamJuzNumber(position.juz));
  return segments.join(' · ');
}
