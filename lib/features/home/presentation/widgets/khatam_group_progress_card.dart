import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';

import 'package:intl/intl.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../../../core/widgets/qf_skeleton.dart';

import '../../../khatam_group/domain/entities/khatam_group.dart';
import '../../../khatam_group/domain/entities/khatam_group_member.dart';
import '../../../khatam_group/presentation/widgets/group_member_avatar.dart';
import 'home_card.dart';
import 'home_card_error.dart';

/// Kartu ringkas Khatam Bareng di dashboard Home.
///
/// Satu widget, **empat wujud**, dipilih lewat [group] dan [isLoading]:
///
/// - [isLoading] `true` → kerangka memuat setinggi kartu dimuat.
/// - [group] `null` (dan tidak memuat) → kartu ajakan "Belum ikut Khatam Bareng".
/// - [group] terisi & [KhatamGroup.isStarted] `true` → bilah progres kolektif.
/// - [group] terisi tapi belum dimulai → catatan "Menunggu dimulai", tanpa
///   bilah progres (belum ada giliran atau progres yang berjalan).
///
/// Angka yang tampil selalu **porsi kolektif** grup, bukan angka pribadi dan
/// bukan peringkat antar-anggota (`docs/khatam-group-ui.md` §2.10). Karena itu
/// tak ada nama anggota yang ditonjolkan — hanya tumpukan avatar sebagai wajah.
///
/// Data grup dibaca lewat `HomeBloc` (`GetMyGroupUseCase`); `home_page.dart`
/// mengoper [group] dan [isLoading] hasilnya ke kartu ini.
///
/// **Kartu ini sengaja tidak memuat riwayat sesi.** Sesi baca grup adalah milik
/// **porsi** relay, bukan milik grup, sehingga tempatnya di kartu "Giliranku"
/// (Detail grup). Menampilkannya di sini akan menyesatkan — angka sesi grup
/// tidak bisa diatribusikan ke pemegang kartu Home mana pun.
class KhatamGroupProgressCard extends StatelessWidget {
  /// Grup milik pengguna, atau `null` bila belum ikut grup.
  final KhatamGroup? group;

  /// Sedang memuat data grup — tampilkan kerangka, bukan kartu ajakan.
  final bool isLoading;

  /// Pesan gagal memuat grup; menampilkan tombol coba lagi.
  final String? errorMessage;
  final VoidCallback? onRetry;

  final VoidCallback? onTap;

  const KhatamGroupProgressCard({
    super.key,
    this.group,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) return _LoadingGroupCard(onTap: onTap);
    final group = this.group;
    if (group != null) return _LoadedGroupCard(group: group, onTap: onTap);
    if (errorMessage != null) {
      return _ErrorGroupCard(message: errorMessage!, onRetry: onRetry);
    }
    return _JoinGroupCard(onTap: onTap);
  }
}

/// Kartu saat data grup sedang dimuat.
///
/// Kartu tetap tampil utuh — wadah, label statis "Khatam Quran Grup", dan
/// pemisah kaki — dan hanya **blok berisi datanya** yang dijadikan kerangka.
/// Dengan begitu pemuatan terasa per bagian, bukan seluruh kartu berkedip.
class _LoadingGroupCard extends StatelessWidget {
  final VoidCallback? onTap;

  const _LoadingGroupCard({this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return _CardShell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.homeGroupKhatamLabel,
            style: typography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 5),

          const QfShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kepala data: nama grup + jumlah anggota, lalu badge mode.
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          QfSkeleton(width: 168, height: 15),
                          SizedBox(height: 6),
                          QfSkeleton(width: 72, height: 11.5),
                        ],
                      ),
                    ),
                    SizedBox(width: QurafySpacing.space2),
                    QfSkeleton(width: 64, height: 18, borderRadius: 100),
                  ],
                ),

                // Badan data: angka persen besar + bilah progres.
                SizedBox(height: 12),
                QfSkeleton(width: 92, height: 25),
                SizedBox(height: 8),
                QfSkeleton(
                  width: double.infinity,
                  height: 6.0,
                  borderRadius: QurafySpacing.radiusPill,
                ),

                // Kaki data: baris avatar + target.
                SizedBox(height: 10),
                Row(
                  children: [
                    QfSkeleton(width: 34, height: 34, borderRadius: 999),
                    SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          QfSkeleton(width: 110, height: 11.5),
                          SizedBox(height: 4),
                          QfSkeleton(width: 80, height: 11.5),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Pemisah statis antar blok, di luar shimmer.
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.edgeSoft),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Kartu keadaan gagal memuat data grup, dengan tombol coba lagi.
class _ErrorGroupCard extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _ErrorGroupCard({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.homeGroupKhatamLabel,
            style: typography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 5),
          HomeCardError(message: message, onRetry: onRetry),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.edgeSoft),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

/// Kartu ajakan untuk pengguna yang belum ikut grup mana pun.
///
/// Tanpa ikon. Sebelumnya ada kotak `accentSoft` berisi `users` di kiri, yang
/// cuma mengulang kata "Bareng" di judulnya sendiri dan menambah satu lagi
/// siluet kartu yang seragam sepanjang dashboard. Judulnya sudah bicara.
class _JoinGroupCard extends StatelessWidget {
  final VoidCallback? onTap;

  const _JoinGroupCard({this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return _CardShell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ikut Khatam Bareng',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.0,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space1),
                Text(
                  'Khatam 30 juz bersama, tiap orang bagiannya sendiri.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Icon(LucideIcons.chevronRight, size: 16, color: colors.muted),
        ],
      ),
    );
  }
}

/// Kartu saat grup sudah ada.
///
/// Isinya dibaca dari atas ke bawah mengikuti pertanyaan pengguna:
///
/// 1. **Grup apa ini** — nama, jumlah anggota, badge mode.
/// 2. **Sudah sejauh apa** — angka besar + bilah progres (bintang utama).
/// 3. **Siapa saja, sampai kapan** — deret wajah + target, dipisah garis tipis.
///
/// Tumpukan avatar sengaja **tidak** lagi menempel di kanan angka: di sana ia
/// berdesakan dengan persen besar di baris yang sempit dan terasa mepet. Kini
/// punya barisnya sendiri di kaki, jadi tiap bulatan punya ruang bernapas.
class _LoadedGroupCard extends StatelessWidget {
  final KhatamGroup group;
  final VoidCallback? onTap;

  const _LoadedGroupCard({required this.group, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return _CardShell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── 1. Kepala: nama grup + jumlah anggota + badge mode ─────────
          //
          // Tanpa kotak ikon. `users` di kotak `accentSoft` dulu berdiri di
          // sini dan di kartu ajakan sekaligus — ikon yang sama, dua kali, di
          // dua kartu yang bersebelahan, sambil tidak mengatakan apa pun yang
          // belum dikatakan "Khatam Keluarga · 6 anggota". Nama grup kini
          // memimpin sendiri, dan siluet khas kartu ini jadi miliknya sendiri
          // (angka besar + bilah), bukan milik dashboard pada umumnya.
          Text(
            context.l10n.homeGroupKhatamLabel,
            style: typography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.0,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.homeGroupMembersCount(group.memberCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              _ModeBadge(mode: group.mode),
            ],
          ),

          // ── 2. Badan: angka besar + bilah progres ──────────────────────
          const SizedBox(height: 12),
          if (group.isStarted)
            _ProgressBlock(percent: group.collectiveProgressPercent)
          else
            _WaitingBlock(memberCount: group.memberCount),

          // ── 3. Kaki: wajah anggota + target ────────────────────────────
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: colors.edgeSoft),
          const SizedBox(height: 10),
          _FooterRow(
            members: group.members,
            targetLabel: context.l10n.homeGroupTargetDate(
              DateFormat(
                'd MMM y',
                Localizations.localeOf(context).toString(),
              ).format(group.targetDate),
            ),
            isHost: group.viewerIsHost,
          ),
        ],
      ),
    );
  }
}

/// Angka persen besar di atas bilah progres penuh lebar.
///
/// Keterangan "progres kolektif" sudah dibawa label bagian dashboard, jadi tak
/// diulang di sini — yang tersisa hanya angka dan bilahnya, tanpa teks yang
/// bersaing di baris yang sama.
class _ProgressBlock extends StatelessWidget {
  final int percent;

  const _ProgressBlock({required this.percent});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final clamped = percent.clamp(0, 100) / 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '$percent%',
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 25.0,
                height: 1.0,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              context.l10n.homeGroupCompletedLabel,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        QfProgressBar(value: clamped, height: 6.0),
      ],
    );
  }
}

/// Badan saat grup belum dimulai: tak ada progres untuk ditonjolkan, jadi yang
/// jadi pusat adalah catatan halus bahwa grup tinggal menunggu host.
///
/// Catatan ini **tanpa ikon**: kalimatnya sudah mengandung kata "Menunggu", jadi
/// `hourglass` di sebelahnya cuma mengulanginya dalam bentuk gambar. Kotak
/// `edgeSoft` yang tenang sudah cukup menandainya sebagai keadaan sementara,
/// bukan keadaan yang perlu ditonjolkan.
class _WaitingBlock extends StatelessWidget {
  final int memberCount;

  const _WaitingBlock({required this.memberCount});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space3,
        vertical: QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      ),
      child: Text(
        context.l10n.homeGroupWaitingHost(memberCount),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: typography.caption.copyWith(
          color: colors.body,
          fontSize: 12.0,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
      ),
    );
  }
}

/// Kaki kartu: deret wajah anggota di kiri, target + peran host di kanan.
///
/// Dua kelompok yang jelas terpisah oleh ruang — bukan lagi beberapa potong
/// metadata yang bersaing di satu baris sempit.
class _FooterRow extends StatelessWidget {
  final List<KhatamGroupMember> members;
  final String targetLabel;
  final bool isHost;

  const _FooterRow({
    required this.members,
    required this.targetLabel,
    required this.isHost,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final meta = typography.caption.copyWith(
      color: colors.muted,
      fontSize: 11.5,
      height: 1.3,
    );

    return Row(
      children: [
        if (members.isNotEmpty) ...[
          _AvatarStack(members: members, size: 34.0),
          const SizedBox(width: QurafySpacing.space3),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.calendarDays, size: 13, color: colors.muted),
                  const SizedBox(width: QurafySpacing.space1),
                  Flexible(
                    child: Text(
                      targetLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: meta,
                    ),
                  ),
                ],
              ),
              if (isHost) ...[
                const SizedBox(height: 2),
                Text(
                  context.l10n.homeGroupYouAreHost,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: meta.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Badge mode grup (Estafet / Khatam Bersama).
///
/// Netral, bukan warna aksen: badge ini keterangan, bukan ajakan. Warna aksen
/// disimpan untuk bilah progres dan ikon, jadi mata tahu ke mana harus pergi.
class _ModeBadge extends StatelessWidget {
  final KhatamGroupMode mode;

  const _ModeBadge({required this.mode});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space2,
        vertical: 3.0,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Text(
        mode.label,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.w600,
          fontSize: 10.0,
        ),
      ),
    );
  }
}

/// Cangkang kartu keempat wujud — memakai [HomeCard] bersama semua kartu Home
/// lain, jadi gaya & spasinya dijamin seragam.
class _CardShell extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _CardShell({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return HomeCard(onTap: onTap, child: child);
  }
}

/// Tumpukan avatar anggota grup.
class _AvatarStack extends StatelessWidget {
  final List<KhatamGroupMember> members;
  final double size;

  const _AvatarStack({required this.members, this.size = 34.0});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final visible = members.take(4).toList();
    const step = 20.0;
    final width = visible.isEmpty ? 0.0 : step * (visible.length - 1) + size;

    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            Positioned(
              left: i * step,
              child: GroupMemberAvatar(
                member: visible[i],
                size: size,
                photo: visible[i].image,
                showRing: true,
                ringColor: colors.surface,
              ),
            ),
        ],
      ),
    );
  }
}
