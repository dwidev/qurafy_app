import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/ramadan_brand.dart';
import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../l10n/khatam_group_labels.dart';
import '../group_member_avatar.dart';

/// Delegate untuk header sliver animasi pada layar Detail grup.
///
/// Menyusut halus saat halaman digulir:
/// - Saat expanded (di puncak): menampilkan nama grup besar, mode + target,
///   avatar anggota bertumpuk, dan tombol pengaturan privasi.
/// - Saat collapsed (terpin di atas): avatar memudar halus, nama grup dan
///   target meramping menjadi app bar tetap dengan garis tepi lembut.
class GroupDetailHeaderDelegate extends SliverPersistentHeaderDelegate {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;
  final double statusBarHeight;
  final Widget? headerLeading;
  final VoidCallback onSettings;
  final bool isDark;

  const GroupDetailHeaderDelegate({
    required this.group,
    required this.members,
    required this.statusBarHeight,
    required this.onSettings,
    required this.isDark,
    this.headerLeading,
  });

  bool get hasLeading => headerLeading != null;

  @override
  double get minExtent => statusBarHeight + kToolbarHeight;

  @override
  double get maxExtent => statusBarHeight + (hasLeading ? 160.0 : 128.0);

  @override
  bool shouldRebuild(covariant GroupDetailHeaderDelegate oldDelegate) {
    return oldDelegate.group != group ||
        oldDelegate.members != members ||
        oldDelegate.statusBarHeight != statusBarHeight ||
        oldDelegate.headerLeading != headerLeading ||
        oldDelegate.isDark != isDark;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final typography = context.typography;

    // Latar header diambil dari token **target** sesuai [isDark], bukan dari
    // `colors.paper` yang sedang di-*lerp* `AnimatedTheme` selama ~200ms saat
    // tema berganti. Kalau memakai token yang ter-lerp, frame-frame awal
    // transisi memakai warna antara (abu-abu pudar) dan header tampak
    // "nyangkut" di warna lama sebelum akhirnya pindah. Sama seperti catatan
    // di `HomePrayerSliverAppBar`.
    final isRamadan = RamadanThemeMarker.isActiveIn(context);
    final headerColor = isRamadan && shrinkOffset <= 0.5 && !overlapsContent
        ? Colors.transparent
        : (isDark ? QurafyColors.dark.paper : QurafyColors.light.paper);

    final collapseDelta = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final progress = (shrinkOffset / collapseDelta).clamp(0.0, 1.0);

    final targetLabel = khatamGroupLongDate(context.l10n, group.targetDate);
    final isComplete =
        group.status == KhatamGroupStatus.completed &&
        group.collectiveProgressPercent >= 100;
    final isEnded = group.status == KhatamGroupStatus.completed && !isComplete;
    final modeLabel = group.mode.localizedLabel(context.l10n);
    final modeIcon = group.mode == KhatamGroupMode.estafet
        ? LucideIcons.repeat2
        : LucideIcons.usersRound;
    final stateSuffix = isComplete
        ? context.l10n.khatamGroupSuffixAlreadyComplete
        : isEnded
        ? context.l10n.khatamGroupSuffixAlreadyEnded
        : (group.daysRemaining == 0
              ? context.l10n.khatamGroupSuffixPastTarget
              : '');

    final expandedTitleOpacity = (1.0 - progress * 1.8).clamp(0.0, 1.0);
    final expandedTitleOffset = Offset(0, -12.0 * progress);

    final collapsedTitleOpacity = ((progress - 0.35) / 0.45).clamp(0.0, 1.0);
    final collapsedTitleOffset = Offset(0, 4.0 * (1.0 - collapsedTitleOpacity));

    final contentLeft = hasLeading ? 52.0 : QurafySpacing.space5;

    // Label jumlah anggota ("5 anggota") hanya tampil saat expanded
    final memberCountLabelOpacity = (1.0 - progress * 2.5).clamp(0.0, 1.0);

    final screenWidth = MediaQuery.sizeOf(context).width;

    // Posisi avatar: naik ke app bar di sebelah tombol gear
    final expandedAvatarLeft = contentLeft;
    final expandedAvatarTop = statusBarHeight + (hasLeading ? 102.0 : 72.0);
    final collapsedAvatarLeft = screenWidth - 130.0;
    final collapsedAvatarTop = statusBarHeight + (kToolbarHeight - 26.0) / 2;

    final avatarLeft = lerpDouble(
      expandedAvatarLeft,
      collapsedAvatarLeft,
      progress,
    )!;
    final avatarTop = lerpDouble(
      expandedAvatarTop,
      collapsedAvatarTop,
      progress,
    )!;
    // Ukuran avatar: **besar saat expanded**, mengecil saat header menciut ke
    // app bar. Transisi ini yang membuat avatar terasa "hidup" — bukan sekadar
    // berpindah tempat.
    final avatarSize = lerpDouble(40.0, 24.0, progress)!;

    final collapsedTitleRightMargin = group.memberCount > 0 ? 120.0 : 56.0;

    return SizedBox.expand(
      child: ClipRect(
        child: Container(
          decoration: BoxDecoration(
            color: headerColor,
            border: progress > 0.05
                ? Border(
                    bottom: BorderSide(
                      color: colors.edgeSoft.withValues(alpha: progress),
                      width: 1.0,
                    ),
                  )
                : null,
            boxShadow: progress > 0.05
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03 * progress),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Konten saat expanded (memudar saat di-scroll)
              if (expandedTitleOpacity > 0.0)
                Positioned(
                  top: statusBarHeight + (hasLeading ? 46.0 : 16.0),
                  left: contentLeft,
                  right: 56.0,
                  child: Opacity(
                    opacity: expandedTitleOpacity,
                    child: Transform.translate(
                      offset: expandedTitleOffset,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.heading.copyWith(
                              color: colors.ink,
                              fontSize: 18.0,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 5.0),
                          Row(
                            children: [
                              Icon(modeIcon, size: 14.0, color: colors.muted),
                              const SizedBox(width: 6.0),
                              Flexible(
                                child: Text(
                                  context.l10n.khatamGroupHeaderMeta(
                                    modeLabel,
                                    targetLabel,
                                    stateSuffix,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Deret avatar anggota: NAIK KE APP BAR SECARA FISIK (tanpa
              // opacity), lalu label "X anggota" di sebelahnya saat expanded.
              //
              // Keduanya duduk dalam **satu** `Row` supaya label selalu menempel
              // setelah tumpukan avatar apa pun jumlahnya — dulu label diletakkan
              // pada offset tetap (`left + 68`), yang menabrak avatar ke-2/ke-3
              // dan badge "+N" saat tumpukannya lebih lebar. Kini `Row` yang
              // mengukur, jadi tak ada lagi yang ketutupan.
              if (group.memberCount > 0)
                Positioned(
                  top: avatarTop,
                  left: avatarLeft,
                  right: QurafySpacing.space5,
                  child: Row(
                    children: [
                      MemberAvatarStack(
                        members: members,
                        total: group.memberCount,
                        size: avatarSize,
                      ),
                      if (memberCountLabelOpacity > 0.0) ...[
                        const SizedBox(width: QurafySpacing.space2 + 2.0),
                        Flexible(
                          child: Opacity(
                            opacity: memberCountLabelOpacity,
                            child: Text(
                              context.l10n.khatamGroupMemberCount(
                                group.memberCount,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontWeight: FontWeight.w500,
                                fontSize: 13.0,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // Judul ringkas saat collapsed (terpin di app bar)
              if (collapsedTitleOpacity > 0.0)
                Positioned(
                  top: statusBarHeight,
                  height: kToolbarHeight,
                  left: contentLeft,
                  right: collapsedTitleRightMargin,
                  child: Opacity(
                    opacity: collapsedTitleOpacity,
                    child: Transform.translate(
                      offset: collapsedTitleOffset,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              group.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.heading.copyWith(
                                color: colors.ink,
                                fontSize: 15.0,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 1.5),
                            Text(
                              context.l10n.khatamGroupHeaderMetaShort(
                                modeLabel,
                                targetLabel,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Tombol kembali di kiri (bila ada, mis. rute detail tautan)
              if (hasLeading)
                Positioned(
                  top: statusBarHeight + (kToolbarHeight - 40.0) / 2,
                  left: QurafySpacing.space2,
                  child: headerLeading!,
                ),

              // Tombol pengaturan di kanan (selalu terpin)
              Positioned(
                top: statusBarHeight + (kToolbarHeight - 44.0) / 2,
                right: QurafySpacing.space3,
                child: FlatIconButton(
                  icon: LucideIcons.settings2,
                  onTap: onSettings,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tumpukan avatar bulat anggota dengan overlap halus.
class MemberAvatarStack extends StatelessWidget {
  final List<KhatamGroupMember> members;
  final int total;
  final double size;

  static const int _maxVisible = 3;

  const MemberAvatarStack({
    super.key,
    required this.members,
    required this.total,
    this.size = 28.0,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final visible = members.take(_maxVisible).toList();
    final hidden = total - visible.length;

    if (visible.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < visible.length; i++)
          Align(
            widthFactor: 0.65,
            child: GroupMemberAvatar(
              member: visible[i],
              size: size,
              photo: visible[i].image,
              showRing: true,
              ringColor: colors.paper,
            ),
          ),
        if (hidden > 0)
          GroupMoreBadge(count: hidden, size: size, ringColor: colors.paper),
      ],
    );
  }
}

/// Tombol ikon polos — tanpa kotak putih, hanya ikon di atas kanvas.
class FlatIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const FlatIconButton({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        // Target sentuh 44px (R-03/R-32): nyaman di layar kecil.
        child: SizedBox(
          width: 44.0,
          height: 44.0,
          child: Icon(icon, size: 20.0, color: colors.body),
        ),
      ),
    );
  }
}
