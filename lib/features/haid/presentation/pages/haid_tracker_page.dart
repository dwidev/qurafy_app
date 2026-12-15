import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/haid_preview_store.dart';
import '../widgets/haid_calendar_card.dart';
import '../widgets/haid_chronicle_section.dart';
import '../widgets/haid_hero_card.dart';
import '../widgets/haid_metrics_strip.dart';
import '../widgets/haid_palette.dart';
import '../widgets/haid_preferences_sheet.dart';

/// Halaman tracker haid dengan palet feminin hangat dan komposisi editorial
/// yang bersih.
///
/// Seluruh data sementara bersumber dari [HaidPreviewStore] sebelum disambung
/// ke API server. Ritme halaman disusun dari kartu fokal status siklus & CTA
/// utama, strip dua metrik terbuka, kalender bulanan bertanda merah, kartu
/// catatan siklus, pintu preferensi, dan catatan sinkronisasi akun.
class HaidTrackerPage extends StatelessWidget {
  const HaidTrackerPage({super.key});

  static const String path = '/settings/haid';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final palette = HaidPalette.of(context);
    final store = HaidPreviewStore.instance;

    return Scaffold(
      backgroundColor: palette.pageTint,
      appBar: AppBar(
        backgroundColor: palette.pageTint,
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
                  border: Border.all(color: palette.roseBorder),
                ),
                child: Icon(
                  LucideIcons.slidersHorizontal,
                  size: 16.0,
                  color: palette.roseInk,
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
          animation: store,
          builder: (context, _) {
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
                  HaidHeroCard(
                    store: store,
                    onPrimaryAction: store.isActive
                        ? store.endToday
                        : store.startToday,
                  ),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidMetricsStrip(store: store),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidCalendarCard(store: store),
                  const SizedBox(height: QurafySpacing.space8),
                  HaidChronicleSection(store: store),
                  const SizedBox(height: QurafySpacing.space6),
                  HaidPreferencesEntryCard(
                    store: store,
                    onTap: () => showHaidPreferencesSheet(context),
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Icon(
                          LucideIcons.lock,
                          size: 13.0,
                          color: palette.roseMuted,
                        ),
                      ),
                      const SizedBox(width: QurafySpacing.space2),
                      Expanded(
                        child: Text(
                          l10n.haidPrivacyNote,
                          style: typography.caption.copyWith(
                            color: palette.roseMuted,
                            fontSize: 12.0,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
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
