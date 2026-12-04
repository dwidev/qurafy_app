import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/router/app_navigator.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../../../core/widgets/qf_snack_bar.dart';

import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/entities/khatam_relay_board.dart';
import '../../../domain/entities/khatam_relay_slot.dart';
import '../../../../quran/domain/entities/position.dart';
import '../../../../share_card/domain/entities/share_card_session_reference.dart';
import '../../bloc/group_detail/group_detail_bloc.dart';
import '../../widgets/group_member_tile.dart';
import '../../widgets/my_turn_deck.dart';

import '../../widgets/detail/group_detail_cards.dart';
import '../../l10n/khatam_group_labels.dart';
import '../../widgets/detail/group_detail_header.dart';
import '../../widgets/detail/group_detail_misc.dart';
import '../../widgets/detail/group_detail_open_slots.dart';
import '../../widgets/detail/group_detail_primitives.dart';
import '../../widgets/detail/group_detail_upcoming.dart';
import '../../widgets/detail/group_slot_sessions_sheet.dart';
import '../../../../../core/errors/error_category.dart';

/// Isi layar Detail grup (`docs` §6 & §8).
///
/// Dipakai sebagai isi tab "Bareng" (lewat `KhatamGroupHomePage`) sekaligus
/// oleh rute tautan langsung. Tidak memegang Scaffold maupun AppBar.
///
/// Bahasa visual: latar `paper` polos, seluruh konten mengalir langsung dengan
/// pemisah tipis dan **tanpa kartu gelap atau kartu terangkat**. Susunannya:
/// kepala grup → jangkar kemajuan (satu angka besar + bilah) → giliranmu hari
/// ini → daftar giliran berikutnya (mode Estafet) → daftar anggota →
/// pengaturan. Hierarki dibangun dari ukuran dan bobot, satu aksen hijau hemat
/// (bilah + centang), tanpa serif.
///
/// Zona "giliranmu" ditentukan `RelaySlot.isMe` (`docs/api-contract.md`
/// §3.20.0) — **bukan** `status`, yang sejak §3.20.0 memakai `scheduled` untuk
/// giliran hari ini yang belum diambil dan `taken` untuk yang sudah diambil:
///  - porsi HARI INI milikku (`isMe:true`), apa pun statusnya → blok + tombol
///    baca ("Mulai baca" saat `scheduled`, "Lanjut baca" saat `taken`, dst.);
///  - porsi hari ini bukan milikku → kartu terbuka/anggota lain;
///  - tak ada porsi hari ini untukku → kartu tenang.
///
/// `timeRange` selalu disajikan sebagai **perkiraan**; yang mengikat adalah
/// `date` (selesai sebelum 24:00). Tombol baca tak pernah disembunyikan di luar
/// `timeRange`.
///
/// Yang tidak pernah tampil: peringkat, daftar penunggak, dan angka anggota
/// tanpa consent (label "Tersembunyi") — lihat `docs/khatam-group-ui.md` §2.
class GroupDetailView extends StatelessWidget {
  /// **Aksi** keluar grup — dipicu saat pengguna mengonfirmasi dialog "Keluar".
  ///
  /// View tidak mengurus keanggotaan sendiri: pemanggil yang mengeksekusi
  /// (mis. `MyGroupBloc.add(LeaveGroupEvent())`). `null` menyembunyikan gerbang
  /// keluar (dipakai untuk host, yang tak boleh keluar).
  final VoidCallback? onLeaveGroup;

  /// **Notifikasi** bahwa grup sudah **terhapus permanen** dan server
  /// mengonfirmasi. Bukan aksi: penghapusan sendiri dilakukan lewat
  /// `GroupDetailBloc` (disediakan pemanggil), lalu callback ini memberitahu
  /// pemanggil supaya bereaksi — memuat ulang grup aktif (tab "Bareng") atau
  /// bernavigasi (rute tautan langsung).
  ///
  /// Selalu dipanggil; pemanggil **wajib** menyediakannya, karena view tidak
  /// lagi menavigasi sendiri setelah penghapusan.
  final VoidCallback? onGroupRemoved;

  /// Tombol opsional di kiri judul grup — mis. tombol "kembali" pada rute
  /// tautan langsung.
  final Widget? headerLeading;

  const GroupDetailView({
    super.key,
    this.onLeaveGroup,
    this.onGroupRemoved,
    this.headerLeading,
  });

  @override
  Widget build(BuildContext context) => _GroupDetailBody(
    onLeaveGroup: onLeaveGroup,
    onGroupRemoved: onGroupRemoved,
    headerLeading: headerLeading,
  );
}

class _GroupDetailBody extends StatelessWidget {
  final VoidCallback? onLeaveGroup;
  final VoidCallback? onGroupRemoved;
  final Widget? headerLeading;

  const _GroupDetailBody({
    this.onLeaveGroup,
    this.onGroupRemoved,
    this.headerLeading,
  });

  void _openReader(
    BuildContext context,
    KhatamRelaySlot slot, {
    Position? resumeFrom,
  }) {
    final group = context.read<GroupDetailBloc>().state.group;
    if (group == null) return;

    // Bila porsi ini milik pemanggil dan sudah punya sesi baca, `resumeFrom`
    // berisi ayat lanjutan (ujung sesi terjauh + 1, §3.20.0). Reader lalu
    // membuka & auto-scroll ke posisi itu alih-alih awal porsi. Pemanggil dari
    // sheet riwayat bisa menimpanya dengan posisi sesi terakhir.
    final resume = resumeFrom ?? slot.resumeFrom;
    final title = resume == null
        ? slot.verseRange
        : slot.verseRangeFrom(resume);

    AppNavigator.openGroupFocusModeSheet(
      context: context,
      groupId: group.id,
      slotId: slot.id,
      title: title,
      groupTitle: group.name,
      startSurah: slot.start?.surah ?? 1,
      startVerse: slot.start?.verse ?? 1,
      startPage: slot.start?.page,
      endSurah: slot.end?.surah ?? 1,
      endVerse: slot.end?.verse ?? 1,
      endPage: slot.end?.page,
      startJuz: slot.start?.juz,
      endJuz: slot.end?.juz,
      resumeSurah: resume?.surah,
      resumeVerse: resume?.verse,
      resumePage: resume?.page,
      resumeJuz: resume?.juz,
    );
  }

  /// Membuka sheet riwayat sesi **satu porsi**.
  ///
  /// Sheet memuat riwayat sendiri lewat `ReadingSessionsCubit` (usecase yang
  /// sama dengan Khatam personal). "Lanjutkan Membaca" dari sheet membuka
  /// reader di **lanjutan sesi terakhir**, bukan awal porsi.
  void _openSessions(BuildContext context, KhatamRelaySlot slot) {
    final group = context.read<GroupDetailBloc>().state.group;
    if (group == null) return;

    GroupSlotSessionsSheet.show(
      context,
      groupId: group.id,
      slot: slot,
      onContinueReading: (resumeFrom) =>
          _openReader(context, slot, resumeFrom: resumeFrom),
    );
  }

  /// Membuka kartu bagikan porsi yang sudah tuntas. Ringkasan dimuat halaman
  /// kartu dari server (§3.20.23), jadi cukup kirim id grup + porsi.
  void _openShareCard(BuildContext context, KhatamRelaySlot slot) {
    final group = context.read<GroupDetailBloc>().state.group;
    if (group == null) return;

    AppNavigator.openShareCardSession(
      context,
      ShareCardRelayReference(groupId: group.id, slotId: slot.id),
    );
  }

  /// Tumpukan "Giliranku": [MyTurnDeck] (mekanik swipe) yang isinya kartu
  /// [MyTurnBlock] per giliran. Index awal diarahkan ke giliran **belum tuntas**
  /// paling awal (paling mendesak); kartu `done` yang lebih tua mengintip kiri.
  ///
  /// [justCompletedSlotId] = id kartu yang baru selesai dibaca; deck
  /// menggesernya halus ke belakang saat id itu berubah (bukan karena swipe).
  Widget _myTurnDeck(
    BuildContext context,
    List<KhatamRelaySlot> slots, {
    String? justCompletedSlotId,
  }) {
    final initialIndex = () {
      final firstUnfinished = slots.indexWhere((s) => !s.isDone);
      if (firstUnfinished >= 0) return firstUnfinished;
      return slots.isEmpty ? 0 : slots.length - 1;
    }();
    final completedIndex = justCompletedSlotId == null
        ? null
        : slots.indexWhere((s) => s.id == justCompletedSlotId);
    return MyTurnDeck(
      count: slots.length,
      initialIndex: initialIndex,
      completedIndex: (completedIndex != null && completedIndex >= 0)
          ? completedIndex
          : null,
      itemBuilder: (context, index) => MyTurnBlock(
        slot: slots[index],
        onRead: () => _openReader(context, slots[index]),
        onOpenSessions: () => _openSessions(context, slots[index]),
        onShare: () => _openShareCard(context, slots[index]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<GroupDetailBloc, GroupDetailState>(
          listenWhen: (previous, current) =>
              current.deleted && !previous.deleted,
          listener: (context, state) {
            QfSnackBar.success(
              context,
              context.l10n.khatamGroupMessageGroupDeleted,
            );
            // Notifikasi ke pemanggil — ia yang tahu harus ke mana (muat ulang
            // tab "Bareng" atau navigasi). View tidak menavigasi sendiri.
            onGroupRemoved?.call();
          },
        ),
        // Hasil "bangun ulang papan" (§3.20.6b): dengarkan saat `isRegenerating`
        // turun dari `true` → `false`, lalu baca pesan sukses/galat terbaru.
        BlocListener<GroupDetailBloc, GroupDetailState>(
          listenWhen: (previous, current) =>
              previous.isRegenerating && !current.isRegenerating,
          listener: (context, state) {
            final message = state.error != null
                ? localizedKhatamGroupError(
                    context.l10n,
                    state.errorCode,
                    state.error,
                  )
                : state.message == null
                ? null
                : localizedKhatamGroupMessage(context.l10n, state.message!);
            if (message == null || message.isEmpty) return;
            QfSnackBar.show(context, message);
          },
        ),
      ],
      child: BlocBuilder<GroupDetailBloc, GroupDetailState>(
        builder: (context, state) {
          if (state.error != null && state.group == null) {
            return DetailError(
              category: errorCategoryFromCode(state.errorCode),
              onRetry: () => context.read<GroupDetailBloc>().add(
                const RefreshGroupDetail(),
              ),
            );
          }
          if (state.isLoading || state.group == null) {
            return const DetailLoading();
          }

          final group = state.group!;
          final isDark = context.theme.brightness == Brightness.dark;

          return Container(
            color: isDark ? QurafyColors.dark.paper : QurafyColors.light.paper,
            child: RefreshIndicator(
              color: context.colors.accent,
              onRefresh: () => _refresh(context),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPersistentHeader(
                    key: ValueKey<bool>(isDark),
                    pinned: true,
                    delegate: GroupDetailHeaderDelegate(
                      group: group,
                      members: state.members,
                      statusBarHeight: MediaQuery.paddingOf(context).top,
                      headerLeading: headerLeading,
                      onSettings: () => context.push(
                        '${AppRouter.khatamGroupDetailPath}/${group.id}/privacy'
                        '?visibility=${state.visibilityOn ? 1 : 0}',
                      ),
                      isDark: isDark,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        bottom: QurafySpacing.space8,
                      ),
                      child: _buildContent(context, state, group),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Seluruh isi halaman di bawah header, disusun per-zona.
  Widget _buildContent(
    BuildContext context,
    GroupDetailState state,
    KhatamGroup group,
  ) {
    final colors = context.colors;
    final typography = context.typography;
    final isEstafet = group.mode == KhatamGroupMode.estafet;
    final isComplete = group.isComplete;

    final orderedMembers = KhatamGroupMember.hostsFirst(state.members);

    final board = isEstafet
        ? KhatamRelayBoard([...state.relaySlots, ...state.openRelaySlots])
        : const KhatamRelayBoard.empty();

    final myTurns = isEstafet
        ? state.myTurnDeckSlots
        : const <KhatamRelaySlot>[];
    final allMyTurnsRead = isEstafet && state.allMyTurnsRead;
    final railSlots = state.openRelaySlots;

    final upcomingSlots = isEstafet
        ? board.upcomingReads()
        : const <KhatamRelaySlot>[];
    final upcomingCount = upcomingSlots.length;
    final listedUpcoming = isEstafet
        ? board.listedUpcoming()
        : const <KhatamRelaySlot>[];
    final daysFact = group.localizedRemainingDaysLabel(context.l10n);

    void takeSlot(KhatamRelaySlot slot) {
      context.read<GroupDetailBloc>().add(TakeRelaySlotEvent(slot.id));
      QfSnackBar.success(context, context.l10n.khatamGroupMessageSlotTaken);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._progressZone(
          context,
          group,
          state,
          isEstafet: isEstafet,
          upcomingCount: upcomingCount,
          daysFact: daysFact,
        ),
        ..._myTurnZone(
          context,
          group,
          isEstafet: isEstafet,
          isComplete: isComplete,
          allMyTurnsRead: allMyTurnsRead,
          myTurns: myTurns,
          justCompletedSlotId: state.justCompletedSlotId,
        ),
        ..._openSlotsZone(
          context,
          state,
          isEstafet: isEstafet,
          railSlots: railSlots,
          takeSlot: takeSlot,
        ),
        ..._upcomingZone(
          context,
          group,
          state,
          isEstafet: isEstafet,
          listedUpcoming: listedUpcoming,
          edgeSoft: colors.edgeSoft,
        ),
        ..._membersZone(
          context,
          group,
          state,
          orderedMembers: orderedMembers,
          edgeSoft: colors.edgeSoft,
        ),
        ..._actionsZone(
          context,
          group,
          state,
          colors: colors,
          typography: typography,
        ),
      ],
    );
  }

  // ── Zona 2: jangkar halaman ──────────────────────────────────────────────
  List<Widget> _progressZone(
    BuildContext context,
    KhatamGroup group,
    GroupDetailState state, {
    required bool isEstafet,
    required int upcomingCount,
    required String daysFact,
  }) {
    return [
      _row(
        ProgressHero(
          percent: group.collectiveProgressPercent,
          ayatLabel: isEstafet
              ? context.l10n.khatamGroupVersesOfTotal(
                  (group.collectiveProgressPercent / 100 * 6236).round(),
                )
              : context.l10n.khatamGroupOfTarget,
          facts: isEstafet
              ? [
                  context.l10n.khatamGroupOpenSlotsCount(state.openRelayCount),
                  context.l10n.khatamGroupSlotsLeft(upcomingCount),
                  daysFact,
                ]
              : [
                  state.bersamaAggregate == null
                      ? context.l10n.khatamGroupNoData
                      : context.l10n.khatamGroupBersamaRead(
                          state.bersamaAggregate!.doneCount,
                          state.bersamaAggregate!.totalCount,
                        ),
                  daysFact,
                ],
        ),
        top: QurafySpacing.space6,
      ),
    ];
  }

  // ── Zona 3: giliranku ────────────────────────────────────────────────────
  List<Widget> _myTurnZone(
    BuildContext context,
    KhatamGroup group, {
    required bool isEstafet,
    required bool isComplete,
    required bool allMyTurnsRead,
    required List<KhatamRelaySlot> myTurns,
    required String? justCompletedSlotId,
  }) {
    if (isComplete) {
      return [
        _row(KhatamCompleteCard(mode: group.mode), top: QurafySpacing.space8),
      ];
    }
    if (allMyTurnsRead) {
      return [_row(const MyTurnsAllReadCard(), top: QurafySpacing.space8)];
    }
    if (isEstafet && myTurns.isNotEmpty) {
      return [
        _row(
          _myTurnDeck(
            context,
            myTurns,
            justCompletedSlotId: justCompletedSlotId,
          ),
          top: QurafySpacing.space8,
        ),
      ];
    }
    return [_row(const NoTurnTodayCard(), top: QurafySpacing.space8)];
  }

  // ── Zona 3b: bagian terbuka untuk diambil (Estafet) ──────────────────────
  List<Widget> _openSlotsZone(
    BuildContext context,
    GroupDetailState state, {
    required bool isEstafet,
    required List<KhatamRelaySlot> railSlots,
    required void Function(KhatamRelaySlot) takeSlot,
  }) {
    if (!isEstafet ||
        state.group?.isReadOnly == true ||
        (railSlots.isEmpty && !state.isLoadingOpenSlots)) {
      return const [];
    }
    return [
      _row(
        OpenSlotsHeader(
          count: state.openRelayCount,
          canRegenerate: state.canRegenerateRelay,
          isRegenerating: state.isRegenerating,
          onRegenerate: () => _confirmRegenerate(context),
        ),
        top: QurafySpacing.space8,
      ),
      _railRow(
        OpenSlotsRail(
          slots: railSlots,
          onTake: takeSlot,
          onEndReached: () => context.read<GroupDetailBloc>().add(
            const LoadMoreOpenRelaySlots(),
          ),
          isLoadingMore:
              state.isLoadingMoreOpenSlots || state.isLoadingOpenSlots,
        ),
        top: QurafySpacing.space3,
      ),
    ];
  }

  // ── Zona 4: giliran berikutnya (Estafet) ─────────────────────────────────
  List<Widget> _upcomingZone(
    BuildContext context,
    KhatamGroup group,
    GroupDetailState state, {
    required bool isEstafet,
    required List<KhatamRelaySlot> listedUpcoming,
    required Color edgeSoft,
  }) {
    if (!isEstafet) return const [];

    return [
      _row(
        SectionLabel(
          title: context.l10n.khatamGroupUpcomingSlots,
          trailing: listedUpcoming.isEmpty ? null : '${listedUpcoming.length}',
        ),
        top: QurafySpacing.space8,
      ),
      ...() {
        final shown = listedUpcoming.take(4).toList();
        if (shown.isEmpty) {
          return [
            _row(
              QuietNote(context.l10n.khatamGroupNoUpcoming),
              top: QurafySpacing.space3,
            ),
          ];
        }
        return [
          for (var i = 0; i < shown.length; i++) ...[
            _row(
              UpcomingSlotRow(slot: shown[i], index: i + 1),
              top: QurafySpacing.space1,
            ),
            if (i < shown.length - 1)
              _row(Hairline(edgeSoft, inset: 44.0), top: QurafySpacing.space1),
          ],
        ];
      }(),
      if (state.relaySlots.length > 4 || state.openRelayCount > 0)
        _row(
          SeeAllRow(
            onTap: () => context.push(
              '${AppRouter.khatamGroupDetailPath}/${group.id}'
              '/rotation?host=${group.isHost ? 1 : 0}'
              // Syarat tombol "Susun ulang" hanya ada di payload Detail
              // (§3.20.3 `canRegenerateRelay`) — dioper ke papan lewat rute.
              '&regenerate=${state.canRegenerateRelay ? 1 : 0}',
            ),
          ),
          top: QurafySpacing.space4,
        ),
    ];
  }

  // ── Zona 5: anggota ──────────────────────────────────────────────────────
  List<Widget> _membersZone(
    BuildContext context,
    KhatamGroup group,
    GroupDetailState state, {
    required List<KhatamGroupMember> orderedMembers,
    required Color edgeSoft,
  }) {
    return [
      _row(
        SectionLabel(
          title: context.l10n.khatamGroupMembers,
          trailing: context.l10n.khatamGroupPeopleCount(state.members.length),
        ),
        top: QurafySpacing.space8,
      ),
      for (var i = 0; i < orderedMembers.length; i++) ...[
        _row(
          GroupMemberTile(
            member: orderedMembers[i],
            viewerIsHost: group.viewerIsHost,
          ),
        ),
        if (i < orderedMembers.length - 1)
          _row(Hairline(edgeSoft, inset: 52.0), top: QurafySpacing.space2),
      ],
    ];
  }

  // ── Zona 5b–akhir: perjalanan, pengaturan host, keluar, hapus, arsip ─────
  List<Widget> _actionsZone(
    BuildContext context,
    KhatamGroup group,
    GroupDetailState state, {
    required QurafyColors colors,
    required QurafyTypography typography,
  }) {
    final isReadOnly = group.isReadOnly;

    return [
      // ── Perjalanan grup — terbuka untuk semua anggota ─────────────────────
      _row(
        SectionLabel(title: context.l10n.khatamGroupJourney),
        top: QurafySpacing.space8,
      ),
      _row(
        SettingsRow(
          icon: LucideIcons.chartNoAxesColumn,
          label: context.l10n.khatamGroupAnalyticsTitle,
          subtitle: context.l10n.khatamGroupAnalyticsSubtitle,
          onTap: () => context.push(
            '${AppRouter.khatamGroupDetailPath}/${group.id}/'
            '${AppRouter.khatamGroupAnalyticsSegment}'
            '?groupName=${Uri.encodeComponent(group.name)}'
            '&mode=${group.mode.wireValue}'
            '&members=${state.members.length}'
            '&host=${group.viewerIsHost ? 1 : 0}'
            '&reveal=${group.isReadOnly ? 1 : 0}'
            '&startDate=${_isoDate(group.startDate)}'
            '&targetDate=${_isoDate(group.targetDate)}',
          ),
        ),
        top: QurafySpacing.space2,
      ),

      // ── Pengaturan host ──────────────────────────────────────────────────
      // Grup tuntas tidak menerima aksi tulis (D4); entri ini disembunyikan.
      if (state.isHost && !isReadOnly) ...[
        _row(
          SectionLabel(title: context.l10n.khatamGroupHostSettings),
          top: QurafySpacing.space8,
        ),
        _row(
          SettingsRow(
            icon: LucideIcons.slidersHorizontal,
            label: context.l10n.khatamGroupManageGroup,
            subtitle: context.l10n.khatamGroupNameAndTarget,
            onTap: () => context.push(
              '${AppRouter.khatamGroupDetailPath}/${group.id}'
              '/settings'
              '?groupName=${Uri.encodeComponent(group.name)}'
              '&targetDate=${_wireDate(group.targetDate)}',
            ),
          ),
          top: QurafySpacing.space2,
        ),
        _row(Hairline(colors.edgeSoft, inset: 32.0), top: QurafySpacing.space1),
        _row(
          SettingsRow(
            icon: LucideIcons.userPlus,
            label: context.l10n.khatamGroupInviteMembers,
            subtitle: context.l10n.khatamGroupInviteMembersDesc,
            onTap: () => context.push(
              '${AppRouter.khatamGroupDetailPath}/${group.id}'
              '/invite?groupName=${Uri.encodeComponent(group.name)}',
            ),
          ),
        ),
      ],

      // ── Gerbang keluar (bukan host) ──────────────────────────────────────
      // Keluar dari grup tuntas ditolak server (D3); jangan tawarkan.
      if (!isReadOnly && onLeaveGroup != null && !group.isHost) ...[
        _row(Hairline(colors.edgeSoft), top: QurafySpacing.space6),
        _row(
          SettingsRow(
            icon: LucideIcons.logOut,
            label: context.l10n.khatamGroupLeaveGroup,
            subtitle: context.l10n.khatamGroupLeaveGroupDesc,
            onTap: () => _confirmLeave(context),
          ),
          top: QurafySpacing.space4,
        ),
      ],

      // ── Zona berbahaya (host) — hapus permanen ───────────────────────────
      // Grup tuntas dihapus dari Detail riwayat (D13), bukan dari sini.
      if (group.isHost && !isReadOnly) ...[
        _row(Hairline(colors.edgeSoft), top: QurafySpacing.space6),
        _row(
          SettingsRow(
            icon: LucideIcons.trash2,
            label: context.l10n.khatamGroupDeleteGroupPermanentDesc,
            subtitle: context.l10n.khatamGroupDeleteGroupPermanentDesc,
            danger: true,
            onTap: () => _confirmDelete(context, group.name),
          ),
          top: QurafySpacing.space4,
        ),
      ],

      // ── Arsip ────────────────────────────────────────────────────────────
      if (group.status == KhatamGroupStatus.archived) ...[
        _row(Hairline(colors.edgeSoft), top: QurafySpacing.space4),
        _row(
          ArchivedNote(
            onRestore: () {
              context.read<GroupDetailBloc>().add(const RestoreGroup());
              QfSnackBar.success(context, context.l10n.khatamGroupRestored);
            },
          ),
          top: QurafySpacing.space4,
        ),
      ],

      // ── Footer ───────────────────────────────────────────────────────────
      _row(
        Center(
          child: Text(
            context.l10n.khatamGroupNoRanking,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
        ),
        top: QurafySpacing.space8,
      ),
    ];
  }

  /// Gutter kiri–kanan halaman. Sedikit lebih lega dari `space4` supaya
  /// konten tidak menempel ke tepi layar.
  static const double _gutter = QurafySpacing.space5;

  Widget _row(Widget child, {double top = 0}) => Padding(
    padding: EdgeInsets.fromLTRB(_gutter, top, _gutter, 0),
    child: child,
  );

  /// Baris untuk bilah geser horizontal: tanpa gutter di kiri–kanan supaya
  /// kartu bisa mengintip ke tepi layar; gutter dipasang sebagai padding di
  /// dalam daftar, bukan memotong bilahnya.
  Widget _railRow(Widget child, {double top = 0}) => Padding(
    padding: EdgeInsets.only(top: top),
    child: child,
  );

  /// Tarik-untuk-menyegarkan: minta BLoC memuat ulang Detail dari server, lalu
  /// tahan indikator sampai state baru benar-benar tiba.
  Future<void> _refresh(BuildContext context) {
    final bloc = context.read<GroupDetailBloc>();
    final done = bloc.stream.firstWhere((s) => !s.isLoading);
    bloc.add(const RefreshGroupDetail());
    return done.then((_) {});
  }

  /// Konfirmasi "bangun ulang papan" (host, §3.20.6b) lalu kirim event.
  Future<void> _confirmRegenerate(BuildContext context) async {
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: context.l10n.khatamGroupRegenerateTitle,
      message: context.l10n.khatamGroupRegenerateBody,
      confirmLabel: context.l10n.khatamGroupRegenerate,
      cancelLabel: context.l10n.commonCancel,
    );
    if (confirmed != true || !context.mounted) return;
    context.read<GroupDetailBloc>().add(const RegenerateRelaySlotsEvent());
  }

  Future<void> _confirmLeave(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colors = dialogContext.colors;
        final typography = dialogContext.typography;
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          ),
          title: Text(
            dialogContext.l10n.khatamGroupLeaveTitle,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 17.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            dialogContext.l10n.khatamGroupLeaveBody,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 14.0,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                dialogContext.l10n.commonCancel,
                style: typography.label.copyWith(
                  color: colors.body,
                  fontWeight: FontWeight.w500,
                  fontSize: 14.0,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                dialogContext.l10n.khatamGroupLeave,
                style: typography.label.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.0,
                ),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == true) onLeaveGroup?.call();
  }

  /// Konfirmasi hapus permanen: pengguna **wajib mengetik "hapus"** agar tombol
  /// konfirmasi aktif. Gerbang mengetik dipilih karena aksi ini tak bisa
  /// dibatalkan dan menghapus grup untuk semua anggota — bukan sekadar keluar.
  Future<void> _confirmDelete(BuildContext context, String groupName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DeleteGroupDialog(groupName: groupName),
    );

    if (confirmed != true || !context.mounted) return;
    context.read<GroupDetailBloc>().add(const DeleteGroup());
  }
}

/// Format tanggal wire `YYYY-MM-DD` untuk dibawa lewat rute ke layar Kelola grup
/// (kontrak memakai format ini untuk `targetDate`).
String _wireDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Format query tanggal `YYYY-MM-DD` (nilai kosong untuk null).
String _isoDate(DateTime? date) {
  if (date == null) return '';
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
