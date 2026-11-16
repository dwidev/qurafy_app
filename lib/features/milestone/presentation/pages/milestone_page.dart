import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../widgets/milestone_trophy_tile.dart';

import '../milestone_demo.dart';

/// Layar Pencapaian: tiga keluarga trofi dengan bobot berbeda.
///
/// Juz adalah perjalanan utama, jadi lencananya paling besar dan paling padat;
/// kegiatan dan khatam turun satu tingkat. Tidak ada kartu, tidak ada panel
/// gelap: hierarki dibawa ukuran lencana, tipografi, dan ruang.
///
/// shortcut: angka masih dummy dari [milestone_demo], diganti state cubit saat
/// `GET /api/v1/milestones` tersedia.
class MilestonePage extends StatelessWidget {
  /// Jumlah juz yang sudah tuntas.
  final int juzCompleted;

  /// Jumlah jadwal yang sudah diselesaikan bersama Qurafy.
  final int schedulesCompleted;

  /// Jumlah khatam yang sudah selesai, termasuk pengulangan.
  final int khatamCount;

  /// Rekor hari streak membaca berturut-turut.
  final int currentStreak;

  /// Kumpulan judul lencana koleksi langka yang sudah didapat.
  final Set<String> unlockedSpecialTitles;

  const MilestonePage({
    super.key,
    this.juzCompleted = kDemoJuzCompleted,
    this.schedulesCompleted = kDemoSchedulesCompleted,
    this.khatamCount = kDemoKhatamCount,
    this.currentStreak = kDemoStreakDays,
    this.unlockedSpecialTitles = kDemoUnlockedSpecialTitles,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Pencapaian',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space4,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TrophyShelf(
              title: 'Kegiatan',
              trophies: kActivityTrophies,
              progress: schedulesCompleted,
              unit: 'jadwal',
              size: 64.0,
              perRow: 3,
              windowSize: 6,
              minTarget: 50,
              onSeeAll: () => context.push(AppRouter.milestoneActivitiesPath),
            ),
            const SizedBox(height: QurafySpacing.space6),
            _TrophyShelf(
              title: 'Istiqamah',
              trophies: kStreakTrophies,
              progress: currentStreak,
              unit: 'hari',
              size: 64.0,
              perRow: 3,
            ),
            const SizedBox(height: QurafySpacing.space6),
            _TrophyShelf(
              title: 'Juz',
              trophies: kJuzTrophies,
              progress: juzCompleted,
              unit: 'juz',
              size: 64.0,
              perRow: 3,
            ),
            const SizedBox(height: QurafySpacing.space6),
            _TrophyShelf(
              title: 'Khatam',
              trophies: kKhatamTrophies,
              progress: khatamCount,
              unit: 'khatam',
              size: 64.0,
              perRow: 3,
            ),
            const SizedBox(height: QurafySpacing.space6),
            _TrophyShelf(
              title: 'Koleksi Langka',
              trophies: kSpecialTrophies,
              progress: 0,
              unit: '',
              size: 64.0,
              perRow: 2,
              isAchieved: (t) => unlockedSpecialTitles.contains(t.title),
              captionBuilder: (t, achieved) {
                if (achieved) return 'Tercapai';
                return switch (t.title) {
                  'Perintis 2026' => 'Akun rilis 2026',
                  'Khatam Ramadan 2027' => 'Khatam di Ramadan',
                  'Penjaga Fajar' => 'Tilawah saat Subuh',
                  'Penjaga Malam' => 'Sepertiga malam',
                  'Ramadan 2027' => 'Aktif di Ramadan',
                  _ => 'Terkunci',
                };
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu keluarga trofi: judul kecil, lalu deret lencana dengan lebar tetap.
class _TrophyShelf extends StatelessWidget {
  final String title;
  final List<MilestoneTrophy> trophies;
  final int progress;
  final String unit;
  final double size;
  final int perRow;

  /// Bila diisi, hanya sekian trofi yang tampil, digeser mengikuti progres.
  final int? windowSize;

  /// Trofi paling awal yang boleh muncul di jendela.
  final int? minTarget;

  /// Ketukan pada trailing; bila diisi, trailing menjadi tautan.
  final VoidCallback? onSeeAll;

  /// Logika khusus apakah trofi tercapai (misal untuk koleksi langka).
  final bool Function(MilestoneTrophy)? isAchieved;

  /// Generator keterangan status di bawah trofi.
  final String Function(MilestoneTrophy, bool)? captionBuilder;

  const _TrophyShelf({
    required this.title,
    required this.trophies,
    required this.progress,
    required this.unit,
    required this.size,
    required this.perRow,
    this.windowSize,
    this.minTarget,
    this.onSeeAll,
    this.isAchieved,
    this.captionBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final achievedCount = trophies.where((trophy) {
      if (isAchieved != null) return isAchieved!(trophy);
      return progress >= trophy.target;
    }).length;
    final visible = _visibleTrophies(achievedCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        QfSectionLabel(
          title,
          trailing: onSeeAll == null
              ? Text(
                  '$achievedCount dari ${trophies.length}',
                  style: typography.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                  ),
                )
              : InkWell(
                  onTap: onSeeAll,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: QurafySpacing.space1,
                      vertical: 2.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$achievedCount dari ${trophies.length}',
                          style: typography.caption.copyWith(
                            fontSize: 12.0,
                            color: colors.muted,
                          ),
                        ),
                        const SizedBox(width: 2.0),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 14.0,
                          color: colors.faint,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        const SizedBox(height: QurafySpacing.space4),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth =
                (constraints.maxWidth - (perRow - 1) * QurafySpacing.space2) /
                perRow;
            return Wrap(
              spacing: QurafySpacing.space2,
              runSpacing: QurafySpacing.space4,
              children: [
                for (final trophy in visible)
                  SizedBox(
                    width: itemWidth,
                    child: Builder(
                      builder: (context) {
                        final achieved = isAchieved != null
                            ? isAchieved!(trophy)
                            : progress >= trophy.target;
                        final isNext =
                            isAchieved == null && trophy.target == _nextTarget;
                        final caption = captionBuilder != null
                            ? captionBuilder!(trophy, achieved)
                            : (achieved
                                  ? 'Tercapai'
                                  : '${trophy.target - progress} $unit lagi');

                        return MilestoneTrophyTile(
                          trophy: trophy,
                          achieved: achieved,
                          isNext: isNext,
                          caption: caption,
                          size: size,
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Jendela trofi yang tampil. Tanpa [windowSize], semua trofi ditampilkan.
extension on _TrophyShelf {
  int get _nextTarget => trophies
      .firstWhere(
        (trophy) => progress < trophy.target,
        orElse: () => trophies.last,
      )
      .target;

  List<MilestoneTrophy> _visibleTrophies(int achievedCount) {
    final size = windowSize;
    if (size == null || trophies.length <= size) return trophies;

    final minStart = minTarget == null
        ? 0
        : trophies.indexWhere((trophy) => trophy.target >= minTarget!);
    final start = achievedCount.clamp(
      minStart < 0 ? 0 : minStart,
      trophies.length - size,
    );
    return trophies.sublist(start, start + size);
  }
}
