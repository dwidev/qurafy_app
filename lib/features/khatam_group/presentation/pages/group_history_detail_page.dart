import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';

import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_archive_summary.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/history/group_history_bloc.dart';
import '../l10n/khatam_group_labels.dart';
import '../widgets/group_history_skeleton.dart';

/// Layar **Detail riwayat grup** — perjalanan satu grup lampau.
///
/// Sepenuhnya **read-only**: tak ada tombol yang mengubah grup. Satu-satunya
/// aksi adalah membuka **analitik** grup itu untuk melihat kemajuannya dulu.
class GroupHistoryDetailPage extends StatelessWidget {
  final String groupId;

  const GroupHistoryDetailPage({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupHistoryDetailBloc>(param1: groupId)
            ..add(const LoadGroupHistoryDetail()),
      child: const _HistoryDetailView(),
    );
  }
}

class _HistoryDetailView extends StatelessWidget {
  const _HistoryDetailView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.l10n.khatamGroupHistoryTitle,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocListener<GroupHistoryDetailBloc, GroupHistoryDetailState>(
        listenWhen: (previous, current) => current.deleted && !previous.deleted,
        listener: (context, _) {
          QfSnackBar.success(
            context,
            context.l10n.khatamGroupMessageGroupDeleted,
          );
          context.go(AppRouter.khatamGroupHistoryPath);
        },
        child: BlocBuilder<GroupHistoryDetailBloc, GroupHistoryDetailState>(
          builder: (context, state) {
            final group = state.group;
            final summary = state.summary;
            if (state.isLoading || group == null || summary == null) {
              return const GroupHistoryDetailSkeleton();
            }
            return _HistoryBody(
              group: group,
              members: state.members,
              summary: summary,
              isDeleting: state.isDeleting,
            );
          },
        ),
      ),
    );
  }
}

class _HistoryBody extends StatelessWidget {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;
  final KhatamGroupArchiveSummary summary;
  final bool isDeleting;

  const _HistoryBody({
    required this.group,
    required this.members,
    required this.summary,
    required this.isDeleting,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space3,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: [
        // ── Kepala riwayat: nama + label status. ────────────────────────
        // w600 (bukan w700) dan tracking lebih longgar: di ukuran 24sp bobot
        // tebal sudah terbaca "berteriak", padahal ini hanya nama grup.
        Text(
          group.name,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 24.0,
            letterSpacing: -0.4,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8.0),
        _StatusLine(summary: summary, group: group),

        const SizedBox(height: QurafySpacing.space5),

        // ── Tutup cerita: progres akhir. ────────────────────────────────
        _HistoryEndCard(
          percent: group.collectiveProgressPercent,
          summary: summary,
        ),

        const SizedBox(height: QurafySpacing.space4),

        // ── Aksi tunggal: buka analitik grup ini. ───────────────────────
        QfButton(
          label: l10n.khatamGroupViewAnalytics,
          icon: LucideIcons.chartNoAxesColumn,
          variant: QfButtonVariant.secondary,
          size: QfButtonSize.lg,
          onPressed: () => context.push(
            '${AppRouter.khatamGroupDetailPath}/${group.id}/'
            '${AppRouter.khatamGroupAnalyticsSegment}'
            '?groupName=${Uri.encodeComponent(group.name)}'
            '&mode=${group.mode.wireValue}'
            '&members=${members.length}'
            '&host=${group.viewerIsHost ? 1 : 0}'
            '&reveal=${group.isReadOnly ? 1 : 0}'
            '&startDate=${_isoDate(group.startDate)}'
            '&targetDate=${_isoDate(group.targetDate)}',
          ),
        ),

        const SizedBox(height: QurafySpacing.space6),

        // ── Anggota yang ikut. ───────────────────────────────────────────
        QfSectionLabel(l10n.khatamGroupWhoJoined),
        const SizedBox(height: QurafySpacing.space3),
        if (members.isEmpty)
          Text(
            l10n.khatamGroupMemberCount(group.memberCount),
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 13.0,
            ),
          )
        else
          Wrap(
            spacing: QurafySpacing.space3,
            runSpacing: QurafySpacing.space3,
            children: [
              for (final member in members)
                _MemberChip(name: member.name, initials: member.initials),
            ],
          ),

        const SizedBox(height: QurafySpacing.space6),

        // ── Catatan read-only. ──────────────────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.info, size: 15.0, color: colors.faint),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                l10n.khatamGroupHistoryReadOnly,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 12.0,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),

        // ── Hapus permanen (host, D13) ───────────────────────────────────
        if (group.viewerIsHost) ...[
          const SizedBox(height: QurafySpacing.space6),
          QfButton(
            label: isDeleting
                ? l10n.khatamGroupDeleting
                : l10n.khatamGroupDeleteGroupPermanentDesc,
            icon: LucideIcons.trash2,
            variant: QfButtonVariant.destructive,
            size: QfButtonSize.md,
            expand: true,
            onPressed: isDeleting ? null : () => _confirmDelete(context),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: context.l10n.khatamGroupDeleteGroupTitle,
      message: context.l10n.khatamGroupDeleteHistoryBody,
      confirmLabel: context.l10n.khatamGroupDelete,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;

    context.read<GroupHistoryDetailBloc>().add(const DeleteHistoryGroup());
  }
}

/// Baris status: label + mode + tanggal berakhir.
class _StatusLine extends StatelessWidget {
  final KhatamGroupArchiveSummary summary;
  final KhatamGroup group;

  const _StatusLine({required this.summary, required this.group});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final isDone =
        summary.status == KhatamGroupArchiveStatus.completed &&
        summary.isComplete;
    final fg = isDone ? colors.accent : colors.muted;

    return Row(
      children: [
        Icon(
          isDone ? LucideIcons.checkCheck : LucideIcons.history,
          size: 15.0,
          color: fg,
        ),
        const SizedBox(width: 7.0),
        Flexible(
          child: Text(
            l10n.khatamGroupHistoryMeta(
              summary.localizedStatusLabel(l10n),
              group.mode.localizedLabel(l10n),
              khatamGroupShortDate(l10n, group.targetDate),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 13.0,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kalimat penutup riwayat: satu angka besar + label status.
class _HistoryEndCard extends StatelessWidget {
  final int percent;
  final KhatamGroupArchiveSummary summary;

  const _HistoryEndCard({required this.percent, required this.summary});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final clamped = percent.clamp(0, 100) / 100.0;
    final isDone =
        summary.status == KhatamGroupArchiveStatus.completed &&
        summary.isComplete;

    return QfSurfaceCard(
      padding: const EdgeInsets.all(QurafySpacing.space5),
      radius: QurafySpacing.radiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDone ? LucideIcons.checkCheck : LucideIcons.archive,
                size: 18.0,
                color: isDone ? colors.accent : colors.muted,
              ),
              const SizedBox(width: 8.0),
              Flexible(
                // Label status sentence case, w500, tanpa tracking: penunjuk
                // keadaan tidak perlu kapital berspasi untuk terbaca.
                child: Text(
                  summary.localizedStatusLabel(l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.label.copyWith(
                    color: isDone ? colors.accent : colors.muted,
                    fontWeight: FontWeight.w500,
                    fontSize: 13.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              // w600, bukan w700: di 34sp bobot medium sudah cukup jadi
              // fokal point; bold hanya menambah berat tanpa menambah makna.
              Text(
                '$percent%',
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 34.0,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  l10n.khatamGroupProgressAtEnd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 13.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          ClipRRect(
            borderRadius: BorderRadius.circular(100.0),
            child: Stack(
              children: [
                Container(height: 7.0, color: colors.edgeSoft),
                FractionallySizedBox(
                  widthFactor: clamped,
                  child: Container(height: 7.0, color: colors.accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip anggota: avatar inisial + nama. Tanpa angka — ini kenangan, bukan skor.
class _MemberChip extends StatelessWidget {
  final String name;
  final String initials;

  const _MemberChip({required this.name, required this.initials});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.fromLTRB(6.0, 6.0, 12.0, 6.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24.0,
            height: 24.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              // Inisial dulu w700 10sp: terlalu pekat untuk lingkaran 24px,
              // dan dua huruf kapital tidak butuh bold untuk dikenali.
              style: typography.caption.copyWith(
                color: colors.accent,
                fontWeight: FontWeight.w500,
                fontSize: 10.5,
              ),
            ),
          ),
          const SizedBox(width: 7.0),
          Text(
            name,
            // w500, sama seperti teks daftar lain — nama orang di sini tidak
            // sedang bersaing dengan apa pun.
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Format query tanggal `YYYY-MM-DD` (nilai kosong untuk null).
String _isoDate(DateTime? date) {
  if (date == null) return '';
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
