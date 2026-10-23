import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_paywall_bottom_sheet.dart';
import '../../../../core/widgets/qf_pro_feature_wrapper.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../bloc/khatam_archive/khatam_archive_bloc.dart';
import '../bloc/khatam_archive/khatam_archive_event.dart';
import '../bloc/khatam_archive/khatam_archive_state.dart';
import '../services/khatam_archive_file_service.dart';
import '../widgets/khatam_archive_card.dart';

class KhatamArchivePage extends StatelessWidget {
  const KhatamArchivePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<KhatamArchiveBloc>()..add(const LoadKhatamArchivesEvent()),
      child: const _KhatamArchivePageView(),
    );
  }
}

class _KhatamArchivePageView extends StatefulWidget {
  const _KhatamArchivePageView();

  @override
  State<_KhatamArchivePageView> createState() => _KhatamArchivePageViewState();
}

class _KhatamArchivePageViewState extends State<_KhatamArchivePageView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 240) {
      context.read<KhatamArchiveBloc>().add(
        const LoadMoreKhatamArchivesEvent(),
      );
    }
  }

  Future<void> _exportCsv(List<int> bytes) async {
    try {
      final result = await getIt<KhatamArchiveFileService>().shareCsv(bytes);
      if (!mounted) return;
      if (result.status == ShareResultStatus.success) {
        QfSnackBar.success(context, 'File CSV dibagikan.');
      }
    } catch (_) {
      if (!mounted) return;
      QfSnackBar.error(context, 'File CSV belum dapat dibuka untuk dibagikan.');
    } finally {
      if (mounted) {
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
          return current is KhatamArchiveError;
        }
        return (previous.exportedCsv == null && current.exportedCsv != null) ||
            (previous.exportError == null && current.exportError != null) ||
            (!previous.exportProRequired && current.exportProRequired);
      },
      listener: (context, state) {
        if (state is KhatamArchiveLoaded) {
          final bytes = state.exportedCsv;
          if (bytes != null) _exportCsv(bytes);
          if (state.exportProRequired) {
            QfPaywallBottomSheet.show(context: context);
            context.read<KhatamArchiveBloc>().add(
              const ClearKhatamArchiveActionEvent(),
            );
            return;
          }
          if (state.exportError != null) {
            QfSnackBar.error(context, state.exportError!);
            context.read<KhatamArchiveBloc>().add(
              const ClearKhatamArchiveActionEvent(),
            );
          }
        }
      },
      builder: (context, state) {
        final archives = state is KhatamArchiveLoaded
            ? state.archives
            : const [];
        final initialLoading =
            state is KhatamArchiveInitial || state is KhatamArchiveLoading;
        final initialError = state is KhatamArchiveError;
        final errorMessage = state is KhatamArchiveError ? state.message : '';
        final loaded = state is KhatamArchiveLoaded ? state : null;

        return Scaffold(
          backgroundColor: colors.paper,
          appBar: AppBar(
            backgroundColor: colors.paper,
            title: Text(
              'Arsip Khatam',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          body: SafeArea(
            child: initialLoading
                ? const _ArchiveLoadingView()
                : initialError
                ? _ArchiveErrorView(
                    message: errorMessage,
                    onRetry: () => context.read<KhatamArchiveBloc>().add(
                      const RetryKhatamArchivesEvent(),
                    ),
                  )
                : RefreshIndicator(
                    color: colors.accent,
                    onRefresh: () async {
                      context.read<KhatamArchiveBloc>().add(
                        const LoadKhatamArchivesEvent(refresh: true),
                      );
                    },
                    child: archives.isEmpty
                        ? const _ArchiveEmptyView()
                        : ListView(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              QurafySpacing.space4,
                              QurafySpacing.space3,
                              QurafySpacing.space4,
                              QurafySpacing.space8,
                            ),
                            children: [
                              Text(
                                'Perjalanan yang telah selesai',
                                style: typography.body.copyWith(
                                  color: colors.ink,
                                  fontSize: 16.0,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space1),
                              Text(
                                'Ringkasan setiap khatam yang berhasil dituntaskan.',
                                style: typography.caption.copyWith(
                                  color: colors.muted,
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space4),
                              for (
                                var index = 0;
                                index < archives.length;
                                index++
                              ) ...[
                                KhatamArchiveCard(
                                  archive: archives[index],
                                  onTap: () => context.push(
                                    '${AppRouter.khatamArchivePath}/${Uri.encodeComponent(archives[index].planId)}',
                                  ),
                                ),
                                if (index < archives.length - 1)
                                  const SizedBox(height: QurafySpacing.space3),
                              ],
                              if (loaded?.listError != null) ...[
                                const SizedBox(height: QurafySpacing.space3),
                                Text(
                                  loaded!.listErrorOnNextPage
                                      ? 'Arsip berikutnya belum dapat dimuat.'
                                      : 'Arsip belum dapat diperbarui.',
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      context.read<KhatamArchiveBloc>().add(
                                        loaded.listErrorOnNextPage
                                            ? const RetryMoreKhatamArchivesEvent()
                                            : const LoadKhatamArchivesEvent(
                                                refresh: true,
                                              ),
                                      ),
                                  child: Text(
                                    loaded.listErrorOnNextPage
                                        ? 'Coba lagi'
                                        : 'Muat ulang',
                                  ),
                                ),
                              ],
                              if (loaded?.isLoadingMore ?? false) ...[
                                const SizedBox(height: QurafySpacing.space3),
                                const _ArchiveLoadingRow(),
                              ],
                              const SizedBox(height: QurafySpacing.space4),
                              QfProFeatureWrapper(
                                featureKey: FeatureKeys.archiveExport,
                                showBadge: true,
                                isLoading: loaded?.isExporting == true,
                                child: QfButton(
                                  onPressed: loaded?.isExporting == true
                                      ? null
                                      : () => context
                                            .read<KhatamArchiveBloc>()
                                            .add(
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
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.0,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                  ),
          ),
        );
      },
    );
  }
}

class _ArchiveEmptyView extends StatelessWidget {
  const _ArchiveEmptyView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: ListView(
        shrinkWrap: true,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(QurafySpacing.space8),
        children: [
          Icon(LucideIcons.archive, size: 32.0, color: colors.muted),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Belum ada arsip khatam',
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 16.0,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Arsip akan muncul setelah kamu menyelesaikan perjalanan khatam.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ArchiveLoadingView extends StatelessWidget {
  const _ArchiveLoadingView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ListView.separated(
      padding: const EdgeInsets.all(QurafySpacing.space4),
      itemCount: 3,
      separatorBuilder: (context, index) =>
          const SizedBox(height: QurafySpacing.space3),
      itemBuilder: (context, index) =>
          _ArchiveLoadingRow(color: colors.edgeSoft),
    );
  }
}

class _ArchiveLoadingRow extends StatelessWidget {
  const _ArchiveLoadingRow({this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132.0,
      decoration: BoxDecoration(
        color: color ?? context.colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
    );
  }
}

class _ArchiveErrorView extends StatelessWidget {
  const _ArchiveErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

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
              'Arsip belum dapat ditampilkan',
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
            const SizedBox(height: QurafySpacing.space3),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw, size: 16.0),
              label: const Text('Coba lagi'),
              style: TextButton.styleFrom(minimumSize: const Size(44.0, 44.0)),
            ),
          ],
        ),
      ),
    );
  }
}
