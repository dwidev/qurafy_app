import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_progress_bar.dart';

import '../../domain/entities/khatam_group_member.dart';
import 'group_member_avatar.dart';

/// Satu baris anggota grup.
///
/// **Tanpa peringkat**: urutan mengikuti daftar apa adanya, tidak pernah
/// diurutkan "paling rajin" (`docs` §2.1). Anggota tanpa consent menampilkan
/// label "Tersembunyi", bukan `0` (§2.2) — **kecuali** dilihat host
/// ([viewerIsHost] `true`): host melihat progres semua anggota, tak ada yang
/// ditutupi.
///
/// Tanpa kapsul: progres adalah angka tebal di kanan, host dan "tersembunyi"
/// adalah teks kecil di bawah nama. Lebih tenang, dan tidak ada tiga pil
/// bertumpuk di satu baris (R-11).
class GroupMemberTile extends StatelessWidget {
  final KhatamGroupMember member;

  /// `true` bila penonton adalah host grup — membuka gerbang consent.
  final bool viewerIsHost;

  const GroupMemberTile({
    super.key,
    required this.member,
    this.viewerIsHost = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final visible = member.visibleProgress(viewerIsHost: viewerIsHost);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          GroupMemberAvatar(member: member, size: 40.0, photo: member.image),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    // Badge "Anda" menandai baris milik pemanggil sendiri.
                    if (member.isMe) ...[
                      const SizedBox(width: QurafySpacing.space2),
                      _MeBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 1.0),
                Row(
                  children: [
                    Text(
                      member.isHost
                          ? l10n.khatamGroupHost
                          : l10n.khatamGroupMember,
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 12.0,
                      ),
                    ),
                    // Anggota yang baru diundang & belum menerima ditandai
                    // badge tenang — bukan angka progres (yang memang tak ada).
                    if (member.isPending) ...[
                      const SizedBox(width: QurafySpacing.space2),
                      _PendingBadge(),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          if (visible != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$visible%',
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.0,
                  ),
                ),
                const SizedBox(height: 5.0),
                _ProgressBar(percent: visible),
              ],
            )
          else
            // Progres tanpa consent: angka **dan** bar diburamkan sebagai
            // isyarat "ada, tapi disembunyikan". Angkanya placeholder — bukan
            // nilai asli — supaya tidak membocorkan besaran (`BR-GROUP-1`).
            // Pembaca layar mendengar "Tersembunyi".
            Semantics(
              label: l10n.khatamGroupHidden,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '88%',
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.0,
                      ),
                    ),
                    const SizedBox(height: 5.0),
                    const _ProgressBar(percent: 88),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bar progres kecil di bawah angka — isyarat visual halus, bukan fokus.
class _ProgressBar extends StatelessWidget {
  final int percent;

  const _ProgressBar({required this.percent});

  /// Lebar tetap agar angka & bar rata kanan di seluruh baris.
  static const double _width = 46.0;

  @override
  Widget build(BuildContext context) {
    final value = percent.clamp(0, 100) / 100.0;

    return SizedBox(
      width: _width,
      child: QfProgressBar(
        value: value,
        height: 4.0,
        borderRadius: BorderRadius.circular(2.0),
      ),
    );
  }
}

/// Badge kecil "Anda" untuk baris pemanggil sendiri.
class _MeBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Text(
        context.l10n.khatamGroupYou,
        style: typography.caption.copyWith(
          color: colors.accent,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Badge kecil "Menunggu" untuk anggota yang belum menerima undangan.
///
/// Netral (`edgeSoft` + teks `muted`) supaya senada dengan palet tenang dan
/// tidak bersaing dengan angka progres di kanan.
class _PendingBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Text(
        context.l10n.khatamGroupMemberPending,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
