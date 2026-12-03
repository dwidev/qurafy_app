import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/khatam_group_archive_summary.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../l10n/khatam_group_labels.dart';
import 'group_member_avatar.dart';

/// Kartu riwayat satu grup — dipakai bersama oleh seksi ringkas di layar
/// pembuka tab "Bareng" dan halaman "Riwayat grup" penuh.
///
/// Satu kartu memuat empat hal: **wajah** (tumpukan anggota), **identitas**
/// (nama grup), **hasil** (label status), dan **seberapa jauh** (bilah progres
/// + porsi tuntas). Sengaja hanya satu kali menyebut status — lewat label di
/// kanan atas — supaya tak ada pengulangan.
///
/// Isi progres tetap tunduk pada aturan grup: angka ditampilkan sebagai porsi
/// kolektif (bukan peringkat), dan anggota tanpa consent tetap "Tersembunyi"
/// pada avatarnya (lihat [GroupMemberAvatar] & `docs` §2).
class GroupHistoryCard extends StatelessWidget {
  final KhatamGroupArchiveSummary summary;

  /// `true` → kartu penuh dengan bayangan lembut (halaman riwayat penuh).
  /// `false` → versi ringkas tanpa bayangan (seksi di layar pembuka).
  final bool elevated;

  final VoidCallback onTap;

  const GroupHistoryCard({
    super.key,
    required this.summary,
    required this.onTap,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final group = summary.group;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Wajah + label hasil ──────────────────────────────────
                Row(
                  children: [
                    _MemberStack(members: group.members),
                    const Spacer(),
                    _StatusBadge(summary: summary),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space3),

                // ── Identitas grup ──────────────────────────────────────
                Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 3.0),
                Text(
                  context.l10n.khatamGroupHistoryCardMeta(
                    group.mode.localizedLabel(context.l10n),
                    summary.memberCount,
                    khatamGroupShortDate(context.l10n, group.targetDate),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),

                // ── Seberapa jauh ───────────────────────────────────────
                _ProgressLine(
                  percent: group.collectiveProgressPercent,
                  done: summary.portionsDone,
                  total: summary.portionsTotal,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tumpukan avatar anggota (maks. 4 + badge +N).
///
/// Anggota tanpa foto tampil sebagai inisial; anggota tanpa consent tetap
/// tampil inisialnya (tak ada angka di avatar, jadi tak ada yang dilanggar).
class _MemberStack extends StatelessWidget {
  final List<KhatamGroupMember> members;

  const _MemberStack({required this.members});

  static const int _max = 4;
  static const double _size = 30.0;
  static const double _overlap = 12.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (members.isEmpty) return const SizedBox(height: _size);

    final visible = members.take(_max).toList();
    final extra = members.length - visible.length;
    final count = visible.length + (extra > 0 ? 1 : 0);
    final width = _overlap * (count - 1) + _size;

    return SizedBox(
      width: width,
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            Positioned(
              left: i * _overlap,
              child: GroupMemberAvatar(
                member: visible[i],
                size: _size,
                photo: visible[i].image,
                showRing: true,
                ringColor: colors.surface,
              ),
            ),
          if (extra > 0)
            Positioned(
              left: visible.length * _overlap,
              child: GroupMoreBadge(
                count: extra,
                size: _size,
                ringColor: colors.surface,
              ),
            ),
        ],
      ),
    );
  }
}

/// Bilah progres tipis + keterangan porsi & persen di atasnya.
class _ProgressLine extends StatelessWidget {
  final int percent;
  final int done;
  final int total;

  const _ProgressLine({
    required this.percent,
    required this.done,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final clamped = percent.clamp(0, 100) / 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                context.l10n.khatamGroupPortionsOf(done, total),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Text(
              '$percent%',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6.0),
        ClipRRect(
          borderRadius: BorderRadius.circular(100.0),
          child: Stack(
            children: [
              Container(height: 5.0, color: colors.edgeSoft),
              FractionallySizedBox(
                widthFactor: clamped,
                child: Container(height: 5.0, color: colors.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Badge status akhir grup: Tuntas (hijau), lainnya netral.
class _StatusBadge extends StatelessWidget {
  final KhatamGroupArchiveSummary summary;

  const _StatusBadge({required this.summary});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final status = summary.status;
    final isDone =
        status == KhatamGroupArchiveStatus.completed && summary.isComplete;
    final bg = isDone ? colors.accentSoft : colors.edgeSoft;
    final fg = isDone ? colors.accent : colors.muted;
    final icon = switch (status) {
      KhatamGroupArchiveStatus.completed => LucideIcons.check,
      KhatamGroupArchiveStatus.left => LucideIcons.logOut,
      KhatamGroupArchiveStatus.archived => LucideIcons.archive,
      KhatamGroupArchiveStatus.active => LucideIcons.circle,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.0, color: fg),
          const SizedBox(width: 4.0),
          Text(
            summary.localizedStatusLabel(context.l10n),
            style: typography.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
