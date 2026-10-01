import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../preview/khatam_archive_preview_data.dart';
import '../widgets/khatam_archive_card.dart';

enum KhatamArchiveViewState { loaded, empty, loading, error }

class KhatamArchivePage extends StatelessWidget {
  const KhatamArchivePage({
    super.key,
    this.archives = khatamArchivePreviewItems,
    this.viewState = KhatamArchiveViewState.loaded,
    this.onRetry,
  });

  final List<KhatamArchivePreview> archives;
  final KhatamArchiveViewState viewState;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Arsip Khatam',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: switch (viewState) {
          KhatamArchiveViewState.loading => const _ArchiveLoadingView(),
          KhatamArchiveViewState.empty => const _ArchiveEmptyView(),
          KhatamArchiveViewState.error => _ArchiveErrorView(onRetry: onRetry),
          KhatamArchiveViewState.loaded => _ArchiveListView(archives: archives),
        },
      ),
    );
  }
}

class _ArchiveListView extends StatelessWidget {
  const _ArchiveListView({required this.archives});

  final List<KhatamArchivePreview> archives;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (archives.isEmpty) return const _ArchiveEmptyView();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        QurafySpacing.space3,
        QurafySpacing.space4,
        QurafySpacing.space8,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(QurafySpacing.space3),
          decoration: BoxDecoration(
            color: colors.edgeSoft,
            borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.info, size: 16.0, color: colors.muted),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  'Preview desain · data contoh, belum terhubung ke akun',
                  style: typography.caption.copyWith(color: colors.body),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space4),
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
          style: typography.caption.copyWith(color: colors.muted),
        ),
        const SizedBox(height: QurafySpacing.space4),
        for (var index = 0; index < archives.length; index++) ...[
          KhatamArchiveCard(
            archive: archives[index],
            onTap: () => context.push(
              '${AppRouter.khatamArchivePath}/${Uri.encodeComponent(archives[index].planId)}',
            ),
          ),
          if (index < archives.length - 1)
            const SizedBox(height: QurafySpacing.space3),
        ],
        const SizedBox(height: QurafySpacing.space6),
        OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(LucideIcons.download, size: 18.0),
          label: const Text('Ekspor riwayat · segera tersedia'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48.0),
          ),
        ),
      ],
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
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
      itemBuilder: (context, index) => Container(
        height: 132.0,
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        ),
      ),
    );
  }
}

class _ArchiveErrorView extends StatelessWidget {
  const _ArchiveErrorView({this.onRetry});

  final VoidCallback? onRetry;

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
              'Coba muat kembali halaman ini.',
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
