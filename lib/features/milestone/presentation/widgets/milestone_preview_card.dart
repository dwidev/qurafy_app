import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_badge.dart';
import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_reveal_dialog.dart';

class _ShowcaseSlot {
  final MilestoneTrophy trophy;
  final bool achieved;
  final bool isHighest;
  final bool isNext;
  final String categoryTag;

  const _ShowcaseSlot({
    required this.trophy,
    required this.achieved,
    this.isHighest = false,
    this.isNext = false,
    required this.categoryTag,
  });
}

/// Tampilan seksi "Pencapaian" di layar Pengaturan:
/// Menampilkan badge tertinggi yang pernah didapat pengguna beserta pencapaian
/// terbaik lintas juz, khatam, dan kegiatan tanpa kotak kartu kaku.
class MilestonePreviewCard extends StatelessWidget {
  /// Jumlah juz yang sudah tuntas menurut server.
  final int juzCompleted;

  /// Jumlah jadwal harian yang sudah tuntas.
  final int schedulesCompleted;

  /// Jumlah kali khatam 30 juz.
  final int khatamCount;

  /// Rekor hari streak berturut-turut.
  final int currentStreak;

  /// Kumpulan judul lencana koleksi langka yang sudah didapat.
  final Set<String> unlockedSpecialTitles;

  /// Ketukan pada tombol "Lihat semua".
  final VoidCallback? onSeeAll;

  const MilestonePreviewCard({
    super.key,
    required this.juzCompleted,
    this.schedulesCompleted = 0,
    this.khatamCount = 0,
    this.currentStreak = 0,
    this.unlockedSpecialTitles = const {},
    this.onSeeAll,
  });

  static const int _visibleSlots = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final highestTrophy = _resolveHighestTrophy();
    final slots = _resolveShowcaseSlots(highestTrophy);

    var lastAchievedIdx = -1;
    for (var i = 0; i < slots.length; i++) {
      if (slots[i].achieved) {
        lastAchievedIdx = i;
      }
    }

    final subtitle = highestTrophy != null
        ? 'Lencana tertinggi: ${highestTrophy.title} · ${_tierName(highestTrophy.tier)}'
        : 'Selesaikan jadwal untuk membuka lencana pertama';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pencapaian',
                    style: typography.heading.copyWith(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    style: typography.caption.copyWith(
                      fontSize: 12.0,
                      color: colors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (onSeeAll != null)
              GestureDetector(
                onTap: onSeeAll,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4.0,
                    horizontal: 2.0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat semua',
                        style: typography.caption.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(width: 3.0),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 14.0,
                        color: colors.accent,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space3 + 4),
        Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 24.0,
              left: 0.0,
              right: 0.0,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final totalW = constraints.maxWidth;
                  final itemW = totalW / slots.length;
                  return CustomPaint(
                    size: Size(totalW, 2.0),
                    painter: _MilestoneTrackPainter(
                      itemWidth: itemW,
                      itemCount: slots.length,
                      lastAchievedIndex: lastAchievedIdx,
                      accentColor: colors.accent,
                      edgeColor: colors.edgeSoft,
                    ),
                  );
                },
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final slot in slots)
                  Expanded(child: _MilestoneTrackItem(slot: slot)),
              ],
            ),
          ],
        ),
      ],
    );
  }

  MilestoneTrophy? _resolveHighestTrophy() {
    final allAchieved = <MilestoneTrophy>[
      ...kJuzTrophies.where((t) => juzCompleted >= t.target),
      ...kActivityTrophies.where((t) => schedulesCompleted >= t.target),
      ...kKhatamTrophies.where((t) => khatamCount >= t.target),
      ...kStreakTrophies.where((t) => currentStreak >= t.target),
      ...kSpecialTrophies.where((t) => unlockedSpecialTitles.contains(t.title)),
    ];

    if (allAchieved.isEmpty) return null;

    allAchieved.sort((a, b) => _scoreTrophy(b).compareTo(_scoreTrophy(a)));
    return allAchieved.first;
  }

  int _scoreTrophy(MilestoneTrophy t) {
    final tierWeight = switch (t.tier) {
      TrophyTier.legendary => 50000,
      TrophyTier.mythic => 40000,
      TrophyTier.epic => 30000,
      TrophyTier.rare => 20000,
      TrophyTier.common => 10000,
    };
    return tierWeight + t.target;
  }

  List<_ShowcaseSlot> _resolveShowcaseSlots(MilestoneTrophy? highest) {
    if (highest == null) {
      return [
        _ShowcaseSlot(
          trophy: kActivityTrophies.first,
          achieved: false,
          isNext: true,
          categoryTag: 'Target',
        ),
        _ShowcaseSlot(
          trophy: kStreakTrophies.first,
          achieved: false,
          categoryTag: 'Target',
        ),
        _ShowcaseSlot(
          trophy: kJuzTrophies.first,
          achieved: false,
          categoryTag: 'Target',
        ),
        _ShowcaseSlot(
          trophy: kSpecialTrophies.first,
          achieved: false,
          categoryTag: 'Target',
        ),
      ];
    }

    final topActivity = kActivityTrophies
        .where((t) => schedulesCompleted >= t.target)
        .lastOrNull;
    final topKhatam = kKhatamTrophies
        .where((t) => khatamCount >= t.target)
        .lastOrNull;
    final topJuz = kJuzTrophies
        .where((t) => juzCompleted >= t.target)
        .lastOrNull;

    final nextTarget =
        kActivityTrophies
            .where((t) => schedulesCompleted < t.target)
            .firstOrNull ??
        kKhatamTrophies.where((t) => khatamCount < t.target).firstOrNull ??
        kJuzTrophies.where((t) => juzCompleted < t.target).firstOrNull;

    final candidateTrophies = <_ShowcaseSlot>[
      _ShowcaseSlot(
        trophy: highest,
        achieved: true,
        isHighest: true,
        categoryTag: 'Tertinggi',
      ),
    ];

    void maybeAdd(MilestoneTrophy? trophy, String tag) {
      if (trophy != null &&
          trophy != highest &&
          !candidateTrophies.any((s) => s.trophy == trophy) &&
          candidateTrophies.length < _visibleSlots - 1) {
        candidateTrophies.add(
          _ShowcaseSlot(trophy: trophy, achieved: true, categoryTag: tag),
        );
      }
    }

    final topStreak = kStreakTrophies
        .where((t) => currentStreak >= t.target)
        .lastOrNull;
    final topSpecial = kSpecialTrophies
        .where((t) => unlockedSpecialTitles.contains(t.title))
        .firstOrNull;

    maybeAdd(topKhatam, 'Khatam');
    maybeAdd(topActivity, 'Jadwal');
    maybeAdd(topStreak, 'Streak');
    maybeAdd(topSpecial, 'Spesial');
    maybeAdd(topJuz, 'Juz');

    final allAchieved = [
      ...kActivityTrophies.where((t) => schedulesCompleted >= t.target),
      ...kKhatamTrophies.where((t) => khatamCount >= t.target),
      ...kJuzTrophies.where((t) => juzCompleted >= t.target),
      ...kStreakTrophies.where((t) => currentStreak >= t.target),
      ...kSpecialTrophies.where((t) => unlockedSpecialTitles.contains(t.title)),
    ]..sort((a, b) => _scoreTrophy(b).compareTo(_scoreTrophy(a)));

    for (final trophy in allAchieved) {
      if (candidateTrophies.length >= _visibleSlots - 1) break;
      if (!candidateTrophies.any((s) => s.trophy == trophy)) {
        candidateTrophies.add(
          _ShowcaseSlot(trophy: trophy, achieved: true, categoryTag: 'Tuntas'),
        );
      }
    }

    final remainingTargets = <MilestoneTrophy>[
      ?nextTarget,
      ...kActivityTrophies.where((t) => schedulesCompleted < t.target),
      ...kStreakTrophies.where((t) => currentStreak < t.target),
      ...kJuzTrophies.where((t) => juzCompleted < t.target),
      ...kKhatamTrophies.where((t) => khatamCount < t.target),
      ...kSpecialTrophies.where(
        (t) => !unlockedSpecialTitles.contains(t.title),
      ),
    ];

    for (final target in remainingTargets) {
      if (candidateTrophies.length >= _visibleSlots) break;
      if (!candidateTrophies.any((s) => s.trophy == target)) {
        candidateTrophies.add(
          _ShowcaseSlot(
            trophy: target,
            achieved: false,
            isNext: !candidateTrophies.any((s) => !s.achieved),
            categoryTag: 'Target',
          ),
        );
      }
    }

    return candidateTrophies.take(_visibleSlots).toList();
  }

  String _tierName(TrophyTier tier) => switch (tier) {
    TrophyTier.common => 'Umum',
    TrophyTier.rare => 'Langka',
    TrophyTier.epic => 'Epik',
    TrophyTier.mythic => 'Mitos',
    TrophyTier.legendary => 'Legendaris',
  };
}

typedef QfMilestonePreviewCard = MilestonePreviewCard;

class _MilestoneTrackPainter extends CustomPainter {
  final double itemWidth;
  final int itemCount;
  final int lastAchievedIndex;
  final Color accentColor;
  final Color edgeColor;

  const _MilestoneTrackPainter({
    required this.itemWidth,
    required this.itemCount,
    required this.lastAchievedIndex,
    required this.accentColor,
    required this.edgeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (itemCount <= 1) return;

    final startX = itemWidth * 0.5;
    final endX = size.width - (itemWidth * 0.5);

    final basePaint = Paint()
      ..color = edgeColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(startX, 0.0), Offset(endX, 0.0), basePaint);

    if (lastAchievedIndex > 0) {
      final activeEndX = startX + (itemWidth * lastAchievedIndex);
      final activePaint = Paint()
        ..color = accentColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(startX, 0.0),
        Offset(activeEndX, 0.0),
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_MilestoneTrackPainter oldDelegate) =>
      oldDelegate.itemWidth != itemWidth ||
      oldDelegate.itemCount != itemCount ||
      oldDelegate.lastAchievedIndex != lastAchievedIndex ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.edgeColor != edgeColor;
}

class _MilestoneTrackItem extends StatelessWidget {
  final _ShowcaseSlot slot;

  const _MilestoneTrackItem({required this.slot});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final trophy = slot.trophy;
    final isHighest = slot.isHighest;
    final isNext = slot.isNext;
    final achieved = slot.achieved;

    return Semantics(
      label:
          '${trophy.title}, ${isHighest
              ? 'lencana tertinggi'
              : achieved
              ? 'tercapai'
              : 'belum tercapai'}',
      button: achieved,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: achieved
            ? () => showTrophyReveal(
                context,
                trophy: trophy,
                achieved: true,
                caption: isHighest ? 'Lencana Tertinggi' : 'Tercapai',
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                if (isHighest)
                  Container(
                    width: 54.0,
                    height: 54.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.accent.withValues(alpha: 0.08),
                      border: Border.all(
                        color: colors.accent.withValues(alpha: 0.35),
                        width: 1.0,
                      ),
                    ),
                  )
                else if (isNext)
                  Container(
                    width: 52.0,
                    height: 52.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.ink.withValues(alpha: 0.04),
                      border: Border.all(color: colors.edgeSoft, width: 1.0),
                    ),
                  ),
                TrophyBadge(
                  target: trophy.target,
                  tier: trophy.tier,
                  achieved: achieved,
                  shape: trophy.shape,
                  size: isHighest ? 50.0 : 48.0,
                  icon: trophy.icon,
                  customLabel: trophy.customLabel,
                  imageAsset: trophy.imageAsset,
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              trophy.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: typography.caption.copyWith(
                fontSize: 11.5,
                fontWeight: isHighest || achieved
                    ? FontWeight.w600
                    : FontWeight.w500,
                color: achieved
                    ? colors.ink
                    : isNext
                    ? colors.ink
                    : colors.muted,
              ),
            ),
            const SizedBox(height: 2.0),
            if (isHighest)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.sparkles, size: 10.0, color: colors.accent),
                  const SizedBox(width: 3.0),
                  Text(
                    'Tertinggi',
                    style: typography.caption.copyWith(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w600,
                      color: colors.accent,
                    ),
                  ),
                ],
              )
            else if (achieved)
              Text(
                slot.categoryTag,
                style: typography.caption.copyWith(
                  fontSize: 10.0,
                  fontWeight: FontWeight.w500,
                  color: colors.muted,
                ),
              )
            else if (isNext)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5.0,
                  vertical: 1.0,
                ),
                decoration: BoxDecoration(
                  color: colors.ink.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(4.0),
                ),
                child: Text(
                  'Target',
                  style: typography.caption.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: colors.ink,
                  ),
                ),
              )
            else
              Text(
                'Terkunci',
                style: typography.caption.copyWith(
                  fontSize: 10.0,
                  color: colors.faint,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
