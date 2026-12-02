import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/di/injection.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/cards/qf_section_label.dart';
import 'package:qurafy_app/core/widgets/qf_info_dialog.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_progress.dart';
import 'package:qurafy_app/features/milestone/domain/entities/milestone_trophy.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../cubit/milestone_cubit.dart';
import '../cubit/milestone_state.dart';
import '../widgets/milestone_trophy_tile.dart';

/// Layar Pencapaian: tiga keluarga trofi dengan bobot berbeda.
///
/// Juz adalah perjalanan utama, jadi lencananya paling besar dan paling padat;
/// kegiatan dan khatam turun satu tingkat. Tidak ada kartu, tidak ada panel
/// gelap: hierarki dibawa ukuran lencana, tipografi, dan ruang.
///
/// Angka berasal dari `GET /api/v1/milestones` (§13.2), bukan konstanta lokal.
class MilestonePage extends StatelessWidget {
  const MilestonePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<MilestoneCubit>()..load(),
      child: const _MilestonePageView(),
    );
  }
}

class _MilestonePageView extends StatelessWidget {
  const _MilestonePageView();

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
      body: BlocBuilder<MilestoneCubit, MilestoneState>(
        builder: (context, state) {
          if (state is MilestoneInitial || state is MilestoneLoading) {
            return const _MilestoneSkeleton();
          }
          if (state is MilestoneError) {
            return _MilestoneErrorView(
              message: state.message,
              onRetry: () => context.read<MilestoneCubit>().load(),
            );
          }

          return _MilestoneShelfList(
            progress: (state as MilestoneLoaded).progress,
          );
        },
      ),
    );
  }
}

class _MilestoneShelfList extends StatelessWidget {
  final MilestoneProgress progress;

  const _MilestoneShelfList({required this.progress});

  @override
  Widget build(BuildContext context) {
    final unlockedCodes = progress.unlockedSpecialCodes;

    return SingleChildScrollView(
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
            progress: progress.schedulesCompleted,
            unit: 'jadwal',
            size: 64.0,
            perRow: 3,
            windowSize: 6,
            info: _kegiatanInfo,
            onSeeAll: () => context.push(AppRouter.milestoneActivitiesPath),
          ),
          const SizedBox(height: QurafySpacing.space6),
          _TrophyShelf(
            title: 'Istiqamah',
            trophies: kStreakTrophies,
            progress: progress.longestStreakDays,
            unit: 'hari',
            size: 64.0,
            perRow: 3,
            info: _istiqamahInfo,
          ),
          const SizedBox(height: QurafySpacing.space6),
          _TrophyShelf(
            title: 'Juz',
            trophies: kJuzTrophies,
            progress: progress.juzCompleted,
            unit: 'juz',
            size: 64.0,
            perRow: 3,
            info: _juzInfo,
          ),
          const SizedBox(height: QurafySpacing.space6),
          _TrophyShelf(
            title: 'Khatam',
            trophies: kKhatamTrophies,
            progress: progress.khatamCount,
            unit: 'khatam',
            size: 64.0,
            perRow: 3,
            info: _khatamInfo,
          ),
          const SizedBox(height: QurafySpacing.space6),
          _TrophyShelf(
            title: 'Koleksi Langka',
            trophies: kSpecialTrophies,
            progress: 0,
            unit: '',
            size: 64.0,
            perRow: 2,
            info: _koleksiLangkaInfo,
            isAchieved: (t) => t.code != null && unlockedCodes.contains(t.code),
            captionBuilder: (t, achieved) {
              if (achieved) return 'Tercapai';
              return switch (t.title) {
                'Perintis Qurafy' => 'Akun tahun rilis Qurafy',
                'Khatam Ramadan 2027' => 'Khatam di Ramadan',
                'Penjaga Fajar' => 'Tilawah saat Subuh',
                'Penjaga Malam' => 'Sepertiga malam',
                'Ramadan 2027' => 'Aktif di Ramadan',
                'Pendukung Qurafy' => 'Dukung Qurafy',
                'Anggota Pro' => 'Langganan Pro perdana',
                _ => 'Terkunci',
              };
            },
          ),
        ],
      ),
    );
  }
}

class _MilestoneSkeleton extends StatelessWidget {
  const _MilestoneSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space4,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: [
        for (var i = 0; i < 4; i++) ...[
          const QfSkeleton(width: 90, height: 13),
          const SizedBox(height: QurafySpacing.space4),
          const QfSkeleton(
            width: double.infinity,
            height: 96,
            borderRadius: 16,
          ),
          const SizedBox(height: QurafySpacing.space6),
        ],
      ],
    );
  }
}

class _MilestoneErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _MilestoneErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(color: colors.muted),
            ),
            const SizedBox(height: QurafySpacing.space3),
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Coba lagi',
                style: typography.body.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _kegiatanInfo = [
  QfInfoSection(
    'Lencana bertambah setiap jadwal tilawah harian yang kamu tuntaskan. '
    'Angkanya dihitung seumur hidup, lintas semua rencana khatam.',
  ),
];

const _istiqamahInfo = [
  QfInfoSection(
    'Tangga hari membaca berturut-turut dari bacaan personal. '
    'Bacaan Khatam Bareng tidak memutus atau menambah streak pribadi.',
  ),
];

const _juzInfo = [
  QfInfoSection(
    'Satu juz dianggap tuntas bila seluruh halamannya sudah tercakup '
    'jadwal yang selesai, boleh dari beberapa rencana. Membaca sebagian '
    'halaman belum menuntaskan juz itu.',
  ),
];

const _khatamInfo = [
  QfInfoSection(
    'Lencana Khatam hanya terbuka bila kamu menuntaskan khatam penuh 30 juz '
    'dari Al-Fatihah ayat 1 dalam satu rencana Qurafy.',
  ),
  QfInfoSection(
    'Rencana yang dimulai dari tengah mushaf — misalnya juz 14 sampai 30 — '
    'tidak dihitung sebagai khatam, tetapi juz yang selesai tetap menambah '
    'lencana Juz.',
  ),
];

const _koleksiLangkaInfo = [
  QfInfoSection(
    'Lencana momen khusus yang tidak memakai tangga angka. Sekali terbuka, '
    'lencana ini tetap tercapai selamanya.',
  ),
];

/// Satu keluarga trofi: judul kecil, lalu deret lencana dengan lebar tetap.
class _TrophyShelf extends StatelessWidget {
  final String title;
  final List<MilestoneTrophy> trophies;
  final int progress;
  final String unit;
  final double size;
  final int perRow;

  /// Bila diisi, hanya sekian trofi yang tampil.
  final int? windowSize;

  /// Penjelasan keluarga lencana; bila ada, ikon `i` muncul di samping judul.
  final List<QfInfoSection>? info;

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
    this.info,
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
          onInfo: info == null
              ? null
              : () => QfInfoDialog.show(
                  context: context,
                  title: title,
                  icon: LucideIcons.info,
                  sections: info!,
                ),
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

    // Jendela bergeser satu halaman penuh (2 baris) hanya setelah halaman
    // sebelumnya tuntas. Selama belum penuh, yang sudah didapat tetap tampil
    // di depan, bukan hilang tergeser satu per satu.
    final pageStart = (achievedCount ~/ size) * size;
    final start = pageStart.clamp(0, trophies.length - size);
    return trophies.sublist(start, start + size);
  }
}
