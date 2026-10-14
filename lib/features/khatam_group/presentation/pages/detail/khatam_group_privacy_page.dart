import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';

import '../../bloc/group_privacy/group_privacy_bloc.dart';

/// Privasi grup — siapa yang bisa melihat kemajuan pribadi.
///
/// Sengaja dibuka untuk **semua anggota** (bukan hanya host), berbeda dari
/// Pengaturan grup yang mengubah identitas grup. Gerbangnya tombol di header
/// layar Detail.
///
/// Nilai sakelar awal ([visibilityOn]) dioper lewat rute — **bukan** dengan
/// menyediakan `GroupDetailBloc` di sini. Layar ini hanya butuh satu boolean
/// yang pemanggilnya (Detail) sudah tahu dari roster; memuat seluruh Detail
/// (`GET /groups/{id}`) demi itu pemborosan panggilan. Penyimpanan dikerjakan
/// [GroupPrivacyBloc] lewat use case yang sama dengan Detail.
class KhatamGroupPrivacyPage extends StatelessWidget {
  final String groupId;

  /// Visibilitas progres pemanggil saat ini (`true` = terlihat, bawaan
  /// kontrak §3.20.0). Dioper pemanggil lewat rute.
  final bool visibilityOn;

  const KhatamGroupPrivacyPage({
    super.key,
    required this.groupId,
    this.visibilityOn = true,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupPrivacyBloc>(param1: groupId)
            ..add(HydrateVisibility(visibilityOn)),
      child: const _GroupPrivacyView(),
    );
  }
}

class _GroupPrivacyView extends StatelessWidget {
  const _GroupPrivacyView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Privasi',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<GroupPrivacyBloc, GroupPrivacyState>(
        builder: (context, state) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              QurafySpacing.space2,
              QurafySpacing.space4,
              QurafySpacing.space8,
            ),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: QurafySpacing.space2,
                ),
                child: Row(
                  children: [
                    Icon(
                      // Ikon mengikuti makna sakelar: ON = tersembunyi (eyeOff).
                      !state.visibilityOn
                          ? LucideIcons.eyeOff
                          : LucideIcons.eye,
                      size: 20.0,
                      color: colors.muted,
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            // Label aksi tetap: sakelar ON = menyembunyikan.
                            'Sembunyikan kemajuanku dari grup',
                            style: typography.body.copyWith(
                              color: colors.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            // Sub-teks menyatakan keadaan saat ini dengan jujur.
                            !state.visibilityOn
                                ? 'Anggota lain tidak bisa melihat progresmu.'
                                : 'Saat ini anggota lain bisa melihat progresmu.',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 12.0,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Sakelar ON = sembunyikan (visibilityOn:false). Bawaan OFF
                    // (terlihat) selaras kontrak §3.20.0.
                    Switch.adaptive(
                      value: !state.visibilityOn,
                      activeThumbColor: colors.accent,
                      onChanged: state.isSaving
                          ? null
                          : (_) => context.read<GroupPrivacyBloc>().add(
                              SetVisibility(!state.visibilityOn),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
