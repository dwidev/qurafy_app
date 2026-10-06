import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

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

    final visible = member.visibleProgress(viewerIsHost: viewerIsHost);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        children: [
          GroupMemberAvatar(member: member, size: 40.0),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 1.0),
                Row(
                  children: [
                    Text(
                      member.isHost ? 'Host' : 'Anggota',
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
            Text(
              '$visible%',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w700,
                fontSize: 15.0,
              ),
            )
          else
            // Progres tanpa consent: angka diburamkan sebagai isyarat "ada, tapi
            // disembunyikan". Angkanya **placeholder** — bukan nilai asli —
            // supaya tidak membocorkan besaran kemajuan (`BR-GROUP-1`). Pembaca
            // layar mendengar "Tersembunyi".
            Semantics(
              label: 'Tersembunyi',
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                child: Text(
                  '88%',
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.0,
                  ),
                ),
              ),
            ),
        ],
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
        GroupMemberStatus.pending.label,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
