import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_theme.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/chips/qf_chip.dart';
import '../../../milestone/domain/entities/milestone_trophy.dart';
import '../../../milestone/presentation/widgets/trophy_badge.dart';
import '../state/ramadan_ui_controller.dart';
import '../widgets/ramadan_ornaments.dart';
import '../widgets/ramadan_status_view.dart';

/// Layar Koleksi Lencana Ramadan 1448 H (`/ramadan/collection`).
///
/// Menampilkan lencana [TrophyBadge] eksisting untuk `ramadan_presence_2027`
/// (`Ramadan 1448 H`) dan `ramadan_khatam_2027` (`Khatam Ramadan 1448 H`)
/// dalam konteks status diraih atau terkunci dari data simulasi lokal.
class RamadanCollectionPage extends StatelessWidget {
  final RamadanUiController? controller;

  const RamadanCollectionPage({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final resolvedController = controller ?? RamadanUiController.instance;
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.ramadanCollectionTitle,
          style: typography.heading.copyWith(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: colors.ink,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: resolvedController,
        builder: (context, _) {
          if (resolvedController.status != RamadanViewStatus.ready) {
            return RamadanStatusView(
              status: resolvedController.status,
              onRetry: resolvedController.retry,
            );
          }

          final profile = resolvedController.profile;
          final presenceTrophy = milestoneTrophyByCode('ramadan_presence_2027');
          final khatamTrophy = milestoneTrophyByCode('ramadan_khatam_2027');

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space2,
                QurafySpacing.space4,
                QurafySpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const RamadanCompactMotif(size: 36.0),
                      const SizedBox(width: QurafySpacing.space3),
                      Expanded(
                        child: Text(
                          l10n.ramadanCollectionSubtitle,
                          style: typography.body.copyWith(
                            fontSize: 14.0,
                            color: colors.muted,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: QurafySpacing.space5),
                  if (presenceTrophy != null)
                    _RamadanTrophyCard(
                      cardKey: const ValueKey('ramadan_trophy_presence'),
                      trophy: presenceTrophy,
                      title: l10n.ramadanCollectionPresenceTitle,
                      description: l10n.ramadanCollectionPresenceDesc,
                      achieved: profile.presenceTrophyAchieved,
                    ),
                  const SizedBox(height: QurafySpacing.space3),
                  if (khatamTrophy != null)
                    _RamadanTrophyCard(
                      cardKey: const ValueKey('ramadan_trophy_khatam'),
                      trophy: khatamTrophy,
                      title: l10n.ramadanCollectionKhatamTitle,
                      description: l10n.ramadanCollectionKhatamDesc,
                      achieved: profile.khatamTrophyAchieved,
                      progressHint: l10n.ramadanCollectionKhatamHint(
                        profile.completedJuz,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kartu detail satu lencana trofi Ramadan dengan [TrophyBadge] eksisting,
/// judul, keterangan, serta status diraih atau terkunci.
class _RamadanTrophyCard extends StatelessWidget {
  final Key cardKey;
  final MilestoneTrophy trophy;
  final String title;
  final String description;
  final bool achieved;
  final String? progressHint;

  const _RamadanTrophyCard({
    required this.cardKey,
    required this.trophy,
    required this.title,
    required this.description,
    required this.achieved,
    this.progressHint,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final ornament = RamadanOrnamentPalette.of(context);

    return QfSurfaceCard(
      key: cardKey,
      padding: QurafySpacing.all4,
      border: Border.all(
        color: achieved ? ornament.goldBorder : colors.edgeSoft,
        width: 1.0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6.0),
            decoration: BoxDecoration(
              color: achieved ? ornament.goldSoft : colors.paper,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: achieved ? ornament.goldBorder : colors.edgeSoft,
              ),
            ),
            child: TrophyBadge(
              target: trophy.target,
              tier: trophy.tier,
              achieved: achieved,
              size: 64.0,
              shape: trophy.shape,
              icon: trophy.icon,
              customLabel: trophy.label,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfChip(
                  label: achieved
                      ? l10n.ramadanCollectionStatusAchieved
                      : l10n.ramadanCollectionStatusLocked,
                  variant: achieved
                      ? QfChipVariant.completed
                      : QfChipVariant.neutral,
                  icon: Icon(
                    achieved ? LucideIcons.checkCircle2 : LucideIcons.lock,
                    size: 12.0,
                    color: achieved ? colors.accent : colors.muted,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  title,
                  style: typography.body.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space1),
                Text(
                  description,
                  style: typography.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                    height: 1.4,
                  ),
                ),
                if (progressHint != null) ...[
                  const SizedBox(height: QurafySpacing.space2),
                  Text(
                    progressHint!,
                    style: typography.label.copyWith(
                      fontSize: 12.0,
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
