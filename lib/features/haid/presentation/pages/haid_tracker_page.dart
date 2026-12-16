import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

import '../../domain/haid_preview_store.dart';
import '../widgets/haid_calendar_card.dart';
import '../widgets/haid_chronicle_section.dart';
import '../widgets/haid_hero_card.dart';
import '../widgets/haid_metrics_strip.dart';
import '../widgets/haid_preferences_sheet.dart';

/// Halaman tracker haid dengan basis identitas visual Qurafy yang bersih dan
/// aksen merah selektif khusus elemen siklus haid.
///
/// Semua data dimuat dari API saat halaman dibuka. Selama belum ada data,
/// kegagalan API tampil sebagai state error dengan tombol coba lagi — tidak ada
/// cadangan lokal. Data yang sudah tampil tetap terlihat saat muat ulang gagal,
/// disertai banner error di atas konten.
class HaidTrackerPage extends StatefulWidget {
  const HaidTrackerPage({super.key});

  static const String path = '/settings/haid';

  @override
  State<HaidTrackerPage> createState() => _HaidTrackerPageState();
}

class _HaidTrackerPageState extends State<HaidTrackerPage> {
  final HaidPreviewStore _store = HaidPreviewStore.instance;

  @override
  void initState() {
    super.initState();
    unawaited(_store.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.haidTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.ink,
            fontSize: 18.0,
            letterSpacing: -0.2,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: QurafySpacing.space3),
            child: IconButton(
              tooltip: l10n.haidPreferencesTitle,
              constraints: const BoxConstraints(
                minWidth: 44.0,
                minHeight: 44.0,
              ),
              padding: EdgeInsets.zero,
              icon: Container(
                width: 38.0,
                height: 38.0,
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.edgeSoft),
                ),
                child: Icon(
                  LucideIcons.slidersHorizontal,
                  size: 16.0,
                  color: colors.ink,
                ),
              ),
              onPressed: () => showHaidPreferencesSheet(context),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: _store,
          builder: (context, _) {
            final hasData = _store.history.isNotEmpty || _store.isActive;
            if (_store.isLoading && !hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_store.errorMessage != null && !hasData) {
              return _HaidErrorState(onRetry: _store.retry);
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space3,
                QurafySpacing.space5,
                QurafySpacing.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_store.errorMessage != null) ...[
                    _HaidInlineError(onRetry: _store.retry),
                    const SizedBox(height: QurafySpacing.space4),
                  ],
                  HaidHeroCard(
                    store: _store,
                    onPrimaryAction: _store.isActive
                        ? _store.endToday
                        : _store.startToday,
                  ),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidMetricsStrip(store: _store),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidCalendarCard(store: _store),
                  const SizedBox(height: QurafySpacing.space8),
                  HaidChronicleSection(store: _store),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidPreferencesEntryCard(
                    store: _store,
                    onTap: () => showHaidPreferencesSheet(context),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// State error penuh saat belum ada data sama sekali.
class _HaidErrorState extends StatelessWidget {
  final Future<void> Function() onRetry;

  const _HaidErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.cloudOff, size: 28.0, color: colors.muted),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              l10n.haidLoadFailedTitle,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              l10n.haidLoadFailedBody,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                height: 1.45,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(
              label: l10n.haidRetryAction,
              variant: QfButtonVariant.secondary,
              onPressed: () => unawaited(onRetry()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Banner ringkas saat muat ulang gagal padahal data lama masih tampil.
class _HaidInlineError extends StatelessWidget {
  final Future<void> Function() onRetry;

  const _HaidInlineError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edge),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.cloudOff, size: 16.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space2),
          Expanded(
            child: Text(
              l10n.haidLoadFailedBody,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          TextButton(
            onPressed: () => unawaited(onRetry()),
            child: Text(
              l10n.haidRetryAction,
              style: typography.label.copyWith(
                color: colors.ink,
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
