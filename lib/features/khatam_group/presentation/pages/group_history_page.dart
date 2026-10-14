import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';

import '../../domain/entities/khatam_group_archive_summary.dart';
import '../bloc/history/group_history_bloc.dart';
import '../widgets/group_history_card.dart';

/// Layar **Riwayat grup** — daftar grup lampau yang pernah diikuti pengguna.
///
/// Satu pengguna hanya mengikuti satu grup aktif; riwayat-lah yang memberi
/// gambaran perjalanan yang sudah dilalui. Tiap baris menampilkan bagaimana
/// grup berakhir (Tuntas / Keluar / Diarsipkan) dan menuntun ke
/// [GroupHistoryDetailPage] — **read-only**, tanpa aksi yang mengubah apa pun.
class GroupHistoryPage extends StatefulWidget {
  const GroupHistoryPage({super.key});

  @override
  State<GroupHistoryPage> createState() => _GroupHistoryPageState();
}

class _GroupHistoryPageState extends State<GroupHistoryPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<KhatamGroupArchiveSummary> _filtered(
    List<KhatamGroupArchiveSummary> all,
  ) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((s) => s.group.name.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
          'Riwayat grup',
          style: context.typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocProvider(
        create: (_) =>
            GetIt.I<GroupHistoryBloc>()..add(const LoadGroupHistory()),
        child: BlocBuilder<GroupHistoryBloc, GroupHistoryState>(
          builder: (context, state) {
            if (state.isLoading && state.summaries.isEmpty) {
              return Center(
                child: CircularProgressIndicator(color: colors.accent),
              );
            }

            final all = state.summaries;
            final groups = _filtered(all);

            return Column(
              children: [
                if (all.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      QurafySpacing.space5,
                      QurafySpacing.space2,
                      QurafySpacing.space5,
                      QurafySpacing.space3,
                    ),
                    child: _SearchField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                Expanded(
                  child: groups.isEmpty
                      ? (all.isEmpty
                            ? const _HistoryEmpty()
                            : const _HistoryNoMatch())
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            QurafySpacing.space5,
                            QurafySpacing.space2,
                            QurafySpacing.space5,
                            QurafySpacing.space8,
                          ),
                          itemCount: groups.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: QurafySpacing.space3),
                          itemBuilder: (context, i) {
                            final summary = groups[i];
                            return GroupHistoryCard(
                              summary: summary,
                              onTap: () => context.push(
                                '${AppRouter.khatamGroupHistoryPath}/'
                                '${summary.group.id}',
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Kolom pencarian riwayat — pil tenang di atas kertas.
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Row(
        children: [
          Icon(LucideIcons.search, size: 18.0, color: colors.faint),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: typography.body.copyWith(
                color: colors.ink,
                fontSize: 14.5,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Cari grup di riwayat',
                hintStyle: typography.body.copyWith(
                  color: colors.faint,
                  fontSize: 14.5,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 14.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keadaan kosong: belum ada grup di riwayat.
class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.0,
              height: 64.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.history, size: 28.0, color: colors.muted),
            ),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              'Belum ada riwayat',
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 17.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              'Grup yang pernah kamu ikuti akan muncul di sini beserta '
              'ringkasan perjalanannya.',
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keadaan saat pencarian tidak menemukan apa pun.
class _HistoryNoMatch extends StatelessWidget {
  const _HistoryNoMatch();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.searchX, size: 30.0, color: colors.faint),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'Tak ada grup yang cocok',
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
