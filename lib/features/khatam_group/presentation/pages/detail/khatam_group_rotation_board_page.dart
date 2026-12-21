import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/data/quran_data.dart';
import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../../../core/widgets/qf_snack_bar.dart';

import '../../../domain/entities/calendar_day.dart';
import '../../../domain/entities/khatam_relay_board.dart';
import '../../../domain/entities/khatam_relay_slot.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../../bloc/rotation_board/group_rotation_board_bloc.dart';
import '../../l10n/khatam_group_labels.dart';
import '../../widgets/group_member_avatar.dart';
import '../../widgets/open_relay_info.dart';

/// Gutter kiri–kanan seluruh halaman. Lega supaya baris timeline tidak menempel
/// ke tepi layar.
const double _gutter = QurafySpacing.space6 + 4.0;

/// Rel waktu: satu garis tegak per grup hari. Pusat garis (_railX) dijaga sama
/// dengan pusat titik status, jadi titik duduk pas di atas garisnya.
const double _railWidth = 1.5;
const double _railX = 5.5;

const double _dotSize = 11.0;

/// Jarak pusat titik dari tepi atas baris — titik pertama sebuah grup dimulai
/// dari sini, dan garis rel berhenti tepat di ketinggian ini juga.
const double _dotCenterY = 9.0;

/// Papan giliran (Estafet) — timeline lengkap seluruh porsi (`docs` §7).
///
/// Selalu urut waktu (hari → jam), **dikelompokkan per hari** supaya panjangnya
/// mudah dipindai, dan tidak pernah dikelompokkan per anggota. Datar di atas
/// kertas seperti layar Detail: tanpa kartu berpanel, hanya rel waktu tipis dan
/// pemisah.
class KhatamGroupRotationBoardPage extends StatelessWidget {
  final String groupId;

  /// Pemanggil adalah host — menampilkan ikon info bagian terbuka.
  final bool isHost;

  /// Tampilkan tombol "Susun ulang". Dioper dari layar Detail yang membuka
  /// halaman ini, memakai `canRegenerateRelay` server (§3.20.3): host + grup
  /// berjalan + ada porsi terbuka di hari mendatang. Endpoint papan (§3.20.4)
  /// tak membawa field ini, jadi halaman tak menebaknya sendiri.
  final bool canRegenerate;

  const KhatamGroupRotationBoardPage({
    super.key,
    required this.groupId,
    this.isHost = false,
    this.canRegenerate = false,
  });

  @override
  Widget build(BuildContext context) {
    // Nama & foto pemegang sudah datang di setiap `RelaySlot.member`
    // (§3.20.0) — jadi layar ini **tak** lagi menyediakan `GroupDetailBloc`
    // hanya untuk mengambil roster. Satu sumber, satu panggilan.
    return BlocProvider(
      create: (_) =>
          GetIt.I<GroupRotationBoardBloc>(param1: groupId)
            ..add(const LoadRelaySlots()),
      child: _RotationBoardView(isHost: isHost, canRegenerate: canRegenerate),
    );
  }
}

class _RotationBoardView extends StatefulWidget {
  final bool isHost;
  final bool canRegenerate;

  const _RotationBoardView({required this.isHost, required this.canRegenerate});

  @override
  State<_RotationBoardView> createState() => _RotationBoardViewState();
}

class _RotationBoardViewState extends State<_RotationBoardView> {
  final ScrollController _scrollController = ScrollController();

  /// Jarak dari dasar (px) saat halaman berikutnya mulai dimuat — sedikit lebih
  /// awal dari dasar agar gulir terasa mulus, bukan tersendat di ujung.
  static const double _loadMoreThreshold = 400.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Muat halaman berikutnya begitu gulir mendekati dasar.
  ///
  /// BLoC sendiri yang menjaga agar tak dobel: [LoadMoreRelaySlots] diabaikan
  /// bila `hasNextPage` sudah habis atau `isLoadingMore` masih berjalan — jadi
  /// listener ini boleh dipanggil sesering gulirannya.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - _loadMoreThreshold) {
      context.read<GroupRotationBoardBloc>().add(const LoadMoreRelaySlots());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocListener<GroupRotationBoardBloc, GroupRotationBoardState>(
      // Hasil "susun ulang papan" (§3.20.6b): dengarkan saat `isRegenerating`
      // turun dari `true` → `false`, lalu baca pesan sukses/galat terbaru.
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
      child: Scaffold(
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
            context.l10n.khatamGroupRotationBoard,
            style: typography.heading.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 18.0,
            ),
          ),
          actions: [
            BlocBuilder<GroupRotationBoardBloc, GroupRotationBoardState>(
              builder: (context, state) {
                return _BoardMenu(
                  isHost: widget.isHost,
                  isRegenerating: state.isRegenerating,
                  canRegenerate: widget.canRegenerate,
                  filter: _BoardFilter(
                    isToday: state.date == 'today',
                    isMine: state.mine,
                    sort: state.sort,
                  ),
                  onFilter: (filter) => _applyFilter(context, filter),
                  onInfo: () => showOpenRelayInfo(context),
                  onRegenerate: () => _confirmRegenerate(context),
                );
              },
            ),
          ],
        ),
        body: BlocBuilder<GroupRotationBoardBloc, GroupRotationBoardState>(
          builder: (context, state) {
            if (state.isLoading) {
              return Center(
                child: CircularProgressIndicator(color: colors.accent),
              );
            }

            final board = KhatamRelayBoard(state.slots);
            final days = board.groupedByDay();

            return ListView(
              controller: _scrollController,
              // Selalu bisa digulir supaya pemicu "muat lebih" tetap terjangkau
              // walau isi papan pendek (halaman pertama < tinggi layar).
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: QurafySpacing.space4,
                bottom: QurafySpacing.space8,
              ),
              children: [
                // Ringkasan tenang di atas: jumlah porsi & yang masih terbuka.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _gutter),
                  child: _BoardSummary(board: board, summary: state.summary),
                ),
                const SizedBox(height: QurafySpacing.space5),
                for (var d = 0; d < days.length; d++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _gutter),
                    child: _DayHeader(day: days[d]),
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  _DayTrack(
                    slots: days[d].slots,
                    onTake: (slot) => _take(context, slot),
                  ),
                  if (d < days.length - 1)
                    const SizedBox(height: QurafySpacing.space5),
                ],
                // Penanda muat halaman berikutnya: spinner kecil yang muncul
                // otomatis saat gulir mendekati dasar (bukan tombol/label lagi).
                if (state.hasNextPage || state.isLoadingMore) ...[
                  const SizedBox(height: QurafySpacing.space5),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(QurafySpacing.space2),
                      child: SizedBox(
                        width: 22.0,
                        height: 22.0,
                        child: state.isLoadingMore
                            ? CircularProgressIndicator(
                                color: colors.accent,
                                strokeWidth: 2.4,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: QurafySpacing.space2),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmRegenerate(BuildContext context) async {
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: context.l10n.khatamGroupRegenerateTitle,
      message: context.l10n.khatamGroupRegenerateBody,
      confirmLabel: context.l10n.khatamGroupRegenerate,
      cancelLabel: context.l10n.commonCancel,
    );
    if (confirmed != true || !context.mounted) return;
    context.read<GroupRotationBoardBloc>().add(const RegenerateBoard());
  }

  void _take(BuildContext context, KhatamRelaySlot slot) {
    context.read<GroupRotationBoardBloc>().add(TakeRelaySlotFromBoard(slot.id));
    QfSnackBar.success(context, context.l10n.khatamGroupMessageSlotTaken);
  }

  /// Terapkan satu pilihan filter dan muat ulang papan dari halaman 1.
  ///
  /// `today`/`mine` adalah toggle; `terbaru`/`terlama` memilih satu urutan.
  void _applyFilter(BuildContext context, _BoardFilter filter) {
    context.read<GroupRotationBoardBloc>().add(
      LoadRelaySlots(
        date: filter.isToday ? 'today' : null,
        mine: filter.isMine,
        sort: filter.sort,
      ),
    );
  }
}

/// Pilihan filter papan giliran — nilai yang dipilih pengguna dari menu.
class _BoardFilter {
  final bool isToday;
  final bool isMine;
  final String sort;

  const _BoardFilter({
    required this.isToday,
    required this.isMine,
    required this.sort,
  });

  @override
  bool operator ==(Object other) =>
      other is _BoardFilter &&
      other.isToday == isToday &&
      other.isMine == isMine &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(isToday, isMine, sort);
}

/// Menu "papan giliran" di app bar — filter multi-pilih yang diterapkan lewat
/// tombol ceklis, meniru pola "Aksi rencana" di layar Khatam personal.
///
/// Alur: pengguna mencentang pilihan (draft, belum ter-apply) → menekan ceklis
/// untuk menerapkan. Setelah ter-apply, ikon menjadi close (reset); bila pilihan
/// diubah lagi, ikon kembali menjadi ceklis. Menutup menu tanpa menekan ceklis
/// (tap di luar) otomatis menerapkan draft yang sedang dicentang.
class _BoardMenu extends StatefulWidget {
  final bool isHost;
  final bool isRegenerating;
  final bool canRegenerate;
  final _BoardFilter filter;
  final ValueChanged<_BoardFilter> onFilter;
  final VoidCallback onInfo;
  final VoidCallback onRegenerate;

  const _BoardMenu({
    required this.isHost,
    required this.isRegenerating,
    required this.canRegenerate,
    required this.filter,
    required this.onFilter,
    required this.onInfo,
    required this.onRegenerate,
  });

  @override
  State<_BoardMenu> createState() => _BoardMenuState();
}

class _BoardMenuState extends State<_BoardMenu> {
  /// Pilihan yang sedang dicentang, belum tentu diterapkan.
  late _BoardFilter _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.filter;
  }

  @override
  void didUpdateWidget(_BoardMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filter != widget.filter) _draft = widget.filter;
  }

  void _setDraft(_BoardFilter draft, void Function(VoidCallback) refresh) {
    setState(() => _draft = draft);
    refresh(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return PopupMenuButton<_BoardMenuResult>(
      onSelected: (result) {
        switch (result) {
          case _BoardMenuResult.apply:
            widget.onFilter(_draft);
          case _BoardMenuResult.reset:
            widget.onFilter(
              const _BoardFilter(isToday: false, isMine: false, sort: 'oldest'),
            );
          case _BoardMenuResult.info:
            widget.onInfo();
          case _BoardMenuResult.regenerate:
            widget.onRegenerate();
        }
      },
      // Menu ditutup tanpa memilih ceklis/aksi (tap di luar / back) → terapkan
      // draft yang sedang dicentang bila ada perubahan.
      onCanceled: () {
        if (_draft != widget.filter) widget.onFilter(_draft);
      },
      tooltip: context.l10n.khatamGroupBoardActions,
      offset: const Offset(0, 6),
      constraints: const BoxConstraints(minWidth: 252.0),
      icon: Icon(
        LucideIcons.slidersHorizontal,
        color: colors.body,
        size: QurafySpacing.space4,
      ),
      itemBuilder: (context) => [
        PopupMenuItem<_BoardMenuResult>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: StatefulBuilder(
            builder: (context, setMenuState) {
              final dirty = _draft != widget.filter;
              final hasActiveFilter =
                  widget.filter.isToday ||
                  widget.filter.isMine ||
                  widget.filter.sort != 'oldest';

              return _BoardMenuPanel(
                isHost: widget.isHost,
                isRegenerating: widget.isRegenerating,
                canRegenerate: widget.canRegenerate,
                draft: _draft,
                dirty: dirty,
                hasActiveFilter: hasActiveFilter,
                onToggleToday: () => _setDraft(
                  _BoardFilter(
                    isToday: !_draft.isToday,
                    isMine: _draft.isMine,
                    sort: _draft.sort,
                  ),
                  setMenuState,
                ),
                onToggleMine: () => _setDraft(
                  _BoardFilter(
                    isToday: _draft.isToday,
                    isMine: !_draft.isMine,
                    sort: _draft.sort,
                  ),
                  setMenuState,
                ),
                onSetSort: (sort) => _setDraft(
                  _BoardFilter(
                    isToday: _draft.isToday,
                    isMine: _draft.isMine,
                    sort: sort,
                  ),
                  setMenuState,
                ),
                onApply: () => Navigator.pop(context, _BoardMenuResult.apply),
                onReset: () => Navigator.pop(context, _BoardMenuResult.reset),
                onInfo: () => Navigator.pop(context, _BoardMenuResult.info),
                onRegenerate: () =>
                    Navigator.pop(context, _BoardMenuResult.regenerate),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Hasil aksi pada panel filter — dipakai menutup menu dan memicu `onSelected`.
enum _BoardMenuResult { apply, reset, info, regenerate }

/// Panel isi menu filter: header (judul + ikon ceklis/close), pilihan hari ini &
/// milik saya, urutan, lalu aksi host.
class _BoardMenuPanel extends StatelessWidget {
  final bool isHost;
  final bool isRegenerating;
  final bool canRegenerate;
  final _BoardFilter draft;
  final bool dirty;
  final bool hasActiveFilter;
  final VoidCallback onToggleToday;
  final VoidCallback onToggleMine;
  final ValueChanged<String> onSetSort;
  final VoidCallback onApply;
  final VoidCallback onReset;
  final VoidCallback onInfo;
  final VoidCallback onRegenerate;

  const _BoardMenuPanel({
    required this.isHost,
    required this.isRegenerating,
    required this.canRegenerate,
    required this.draft,
    required this.dirty,
    required this.hasActiveFilter,
    required this.onToggleToday,
    required this.onToggleMine,
    required this.onSetSort,
    required this.onApply,
    required this.onReset,
    required this.onInfo,
    required this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Ikon pojok kanan header: ceklis (terapkan, hijau) saat ada perubahan
    // draft; close (reset, merah) saat tak ada perubahan namun ada filter aktif.
    final headerIcon = dirty ? LucideIcons.check : LucideIcons.x;
    final headerIconColor = dirty ? colors.accent : colors.danger;
    final headerBulletColor = dirty
        ? colors.accent.withValues(alpha: 0.12)
        : colors.danger.withValues(alpha: 0.12);
    final VoidCallback? headerAction = dirty
        ? onApply
        : (hasActiveFilter ? onReset : null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header: judul + ikon ceklis/close di pojok kanan.
        InkWell(
          onTap: headerAction,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              QurafySpacing.space4,
              12.0,
              QurafySpacing.space3,
              8.0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.khatamGroupBoardLabel,
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                // Ikon pojok kanan hanya muncul bila relevan: ceklis (terapkan)
                // saat draft berubah, atau silang (reset) saat ada filter aktif.
                // Tanpa filter & tanpa perubahan → kosong, agar tak membingungkan.
                if (headerAction != null)
                  Container(
                    padding: const EdgeInsets.all(6.0),
                    decoration: BoxDecoration(
                      color: headerBulletColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(headerIcon, size: 13.0, color: headerIconColor),
                  ),
              ],
            ),
          ),
        ),
        _ToggleItem(
          icon: LucideIcons.calendarDays,
          label: context.l10n.coreTodayLabel,
          checked: draft.isToday,
          onTap: onToggleToday,
        ),
        _ToggleItem(
          icon: LucideIcons.userRound,
          label: context.l10n.khatamGroupMine,
          checked: draft.isMine,
          onTap: onToggleMine,
        ),
        const Divider(height: 1.0),
        _ToggleItem(
          icon: LucideIcons.arrowUpWideNarrow,
          label: context.l10n.khatamGroupFromStart,
          checked: draft.sort == 'oldest',
          onTap: () => onSetSort('oldest'),
        ),
        _ToggleItem(
          icon: LucideIcons.arrowDownWideNarrow,
          label: context.l10n.khatamGroupFromEnd,
          checked: draft.sort == 'newest',
          onTap: () => onSetSort('newest'),
        ),
        if (isHost) ...[
          const Divider(height: 1.0),
          _ActionItem(
            icon: LucideIcons.info,
            label: context.l10n.khatamGroupOpenSlotInfo,
            onTap: onInfo,
          ),
          if (canRegenerate)
            _ActionItem(
              icon: LucideIcons.refreshCw,
              label: isRegenerating
                  ? context.l10n.khatamGroupRegenerating
                  : context.l10n.khatamGroupRegenerate,
              enabled: !isRegenerating,
              onTap: onRegenerate,
            ),
        ],
      ],
    );
  }
}

/// Baris pilihan yang bisa dicentang (toggle) — tidak menutup menu.
class _ToggleItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool checked;
  final VoidCallback onTap;

  const _ToggleItem({
    required this.icon,
    required this.label,
    required this.checked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: 12.0,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.0, color: colors.body),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (checked)
              Icon(LucideIcons.check, size: 16.0, color: colors.accent),
          ],
        ),
      ),
    );
  }
}

/// Baris aksi (bukan toggle) yang menutup menu saat dipilih.
class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.label,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: 12.0,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.0, color: enabled ? colors.body : colors.faint),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: enabled ? colors.ink : colors.faint,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ringkasan tenang di atas papan: berapa porsi dan berapa yang masih terbuka.
class _BoardSummary extends StatelessWidget {
  final KhatamRelayBoard board;

  /// Ringkasan agregat dari backend (§3.20.4 `summary`) — dipakai bila ada,
  /// supaya angka benar walau klien hanya memuat satu halaman. Bila `null`,
  /// fallback ke hitungan dari daftar yang sudah dimuat.
  final RelaySlotSummary? summary;

  const _BoardSummary({required this.board, this.summary});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final total = summary?.totalSlots ?? board.total;
    final done = summary?.doneSlots ?? board.doneCount;
    final open = summary?.openSlots ?? board.openCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.khatamGroupBoardSummary(total, done),
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 19.0,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          open == 0
              ? context.l10n.khatamGroupAllSlotsClaimed
              : context.l10n.khatamGroupOpenSlotsRemaining(open),
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 13.0,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Judul hari: "Hari ini", "Besok", atau "Hari N · 12 Mei".
class _DayHeader extends StatelessWidget {
  final KhatamRelayDay day;

  const _DayHeader({required this.day});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final now = DateTime.now();
    final date = day.date;
    final diff = calendarDaysBetween(date, now);

    final String primary;
    if (diff == 0) {
      primary = context.l10n.coreTodayLabel;
    } else if (diff == 1) {
      primary = context.l10n.khatamGroupTomorrow;
    } else {
      primary = context.l10n.khatamGroupDayNumber(day.slots.first.dayNumber);
    }
    final dateLabel = khatamGroupShortDate(context.l10n, date);

    // Hari dianggap "tuntas" bila seluruh porsinya berstatus `done`.
    final allDone = day.slots.isNotEmpty && day.slots.every((s) => s.isDone);

    return Row(
      children: [
        Text(
          primary,
          style: typography.body.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 14.0,
          ),
        ),
        const SizedBox(width: 8.0),
        Text(
          dateLabel,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 12.5,
          ),
        ),
        if (allDone) ...[const SizedBox(width: 8.0), _DayCompleteBadge()],
        const Spacer(),
        if (!allDone)
          Text(
            context.l10n.khatamGroupSlotCount(day.slots.length),
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 12.0,
            ),
          ),
      ],
    );
  }
}

/// Badge hijau lembut yang menandai satu hari sudah tuntas seluruhnya — semua
/// porsi berstatus `done`. Ditaruh tepat di samping nama hari & tanggal sebagai
/// penanda ringkas, bukan teks bercampur di ujung kanan baris.
class _DayCompleteBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.check, size: 12.0, color: colors.accent),
          const SizedBox(width: 4.0),
          Text(
            context.l10n.khatamGroupCompleted,
            style: typography.caption.copyWith(
              color: colors.accent,
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rel waktu satu **grup hari**: garis kontinu dari titik pertama sampai titik
/// terakhir, baris-baris porsi ditumpuk di atasnya.
///
/// Tiap baris menggambar **potongan** relnya sendiri, tetapi potongan itu
/// ditarik dari tepi baris ke tepi baris — jadi saat ditumpuk rapat mereka
/// menyambung jadi satu garis utuh. Tidak ada celah karena tak ada pengukuran
/// tinggi manual: baris pertama berhenti di bawah titiknya, baris terakhir
/// berhenti di atas titiknya, baris tengah penuh.
class _DayTrack extends StatelessWidget {
  final List<KhatamRelaySlot> slots;
  final ValueChanged<KhatamRelaySlot> onTake;

  const _DayTrack({required this.slots, required this.onTake});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: _gutter, right: _gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < slots.length; i++)
            _TimelineRow(
              slot: slots[i],
              isFirst: i == 0,
              isLast: i == slots.length - 1,
              onTake: slots[i].isOpenForRelay ? () => onTake(slots[i]) : null,
            ),
        ],
      ),
    );
  }
}

/// Satu porsi pada rel waktu: potongan rel + titik status + isi baris.
///
/// Datar, tanpa kartu. Warna titik menandai status (selesai = hijau, berjalan =
/// hijau berdenyut, terjadwal = titik kosong, terlewat = redup). Tombol ambil
/// tampil inline bila porsi terbuka.
///
/// Potongan rel ditarik dari tepi atas ke tepi bawah baris — kecuali baris
/// pertama (mulai dari titiknya) dan terakhir (berhenti di titiknya) — sehingga
/// baris-baris yang berdempet menyambung jadi satu garis.
class _TimelineRow extends StatelessWidget {
  final KhatamRelaySlot slot;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTake;

  const _TimelineRow({
    required this.slot,
    required this.isFirst,
    required this.isLast,
    this.onTake,
  });

  /// Porsi milik pemanggil — ditentukan [KhatamRelaySlot.isMe], bukan
  /// kecocokan nama atau `status` (`docs/api-contract.md` §3.20.0).
  bool get _isMine => slot.isMine;

  /// Porsi **lewat, milik pemanggil, tapi belum selesai dibaca** (`taken`):
  /// hari sudah lewat sementara status masih "Diambil". Titiknya dibuat abu-abu
  /// alih-alih hijau — jangan menyorot porsi yang sudah lewat waktunya.
  bool get _mutedTaken => slot.isMine && slot.isPast() && slot.isTaken;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final holder = slot.member;
    final startTime = slot.timeRange.split('–').first.trim();

    // IntrinsicHeight memberi tinggi pasti ke baris, sehingga rel bisa
    // `stretch` setinggi isinya. Aman karena rel kini `SizedBox`+`Stack`, bukan
    // `Expanded` (yang dulu membuat tinggi tak terukur).
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Rel: potongan garis + titik, tepat setinggi barisnya. ─────
          SizedBox(
            width: _gutter,
            child: _RailSegment(
              status: slot.status,
              mutedTaken: _mutedTaken,
              isOnly: isFirst && isLast,
              showAbove: !isFirst,
              showBelow: !isLast,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: QurafySpacing.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris 1: jam + (khusus) label "milikku" · nama surah Arab.
                  // Tingginya dikunci tepat 2 × _dotCenterY dan isinya di-center
                  // vertikal, sehingga pusat teks jam **selalu** segaris dengan
                  // pusat titik status di rel — tak tergantung metric font.
                  SizedBox(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          startTime,
                          style: typography.body.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.0,
                          ),
                        ),
                        if (_isMine) ...[
                          const SizedBox(width: 8.0),
                          _MineChip(),
                        ],
                        const Spacer(),
                        _BoardArabicSurah(surah: slot.start?.surah),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5.0),
                  // Baris 2: rentang bacaan (tegas).
                  Text(
                    slot.verseRange,
                    style: typography.heading.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 15.5,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  // Baris 3: pemegang + status.
                  Row(
                    children: [
                      if (_isMine)
                        Container(
                          width: 6.0,
                          height: 6.0,
                          decoration: BoxDecoration(
                            color: colors.accent,
                            shape: BoxShape.circle,
                          ),
                        )
                      else if (holder != null)
                        RelaySlotAvatar(member: holder, size: 18.0)
                      else
                        Icon(
                          LucideIcons.userRound,
                          size: 13.0,
                          color: colors.faint,
                        ),
                      const SizedBox(width: 6.0),
                      Expanded(
                        child: Text(
                          _isMine
                              ? context.l10n.khatamGroupYours
                              : slot.localizedHolderLabel(context.l10n),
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
                  if (onTake != null) ...[
                    const SizedBox(height: QurafySpacing.space3),
                    _TakeInline(onTake: onTake!),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Potongan rel satu baris: garis di atas & bawah titik + titik status itu
/// sendiri.
///
/// Garis diletakkan di `_railX`, titik dipusatkan di x yang sama. Garisnya
/// dibiarkan menyentuh tepi atas & bawah baris ([showAbove]/[showBelow]) supaya
/// baris yang berurutan menyambung jadi satu garis tanpa celah. Baris tunggal
/// ([isOnly]) tidak punya garis sama sekali — hanya titik.
class _RailSegment extends StatelessWidget {
  final RelayStatus status;

  /// Titik `taken` yang harus ditampilkan abu-abu (porsi lewat milik pemanggil
  /// yang belum selesai dibaca) alih-alih hijau.
  final bool mutedTaken;
  final bool isOnly;
  final bool showAbove;
  final bool showBelow;

  const _RailSegment({
    required this.status,
    required this.mutedTaken,
    required this.isOnly,
    required this.showAbove,
    required this.showBelow,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Stack(
      // Titik berikon (16px) lebih lebar dari sumbu rel (_railX 5.5), sehingga
      // tepinya sedikit keluar kotak Stack — jangan dipotong.
      clipBehavior: Clip.none,
      children: [
        if (!isOnly && showAbove)
          Positioned(
            top: 0,
            bottom: null,
            height: _dotCenterY,
            left: _railX - _railWidth / 2,
            child: Container(width: _railWidth, color: colors.edgeSoft),
          ),
        // Garis bawah: dari pusat titik turun ke tepi bawah baris.
        if (!isOnly && showBelow)
          Positioned(
            top: _dotCenterY,
            bottom: 0,
            left: _railX - _railWidth / 2,
            child: Container(width: _railWidth, color: colors.edgeSoft),
          ),
        // Titik status, dipusatkan di _railX.
        _StatusDot(status: status, mutedTaken: mutedTaken),
      ],
    );
  }
}

/// Titik status pada rel waktu.
///
/// - `done` → lingkaran **gradien hijau** + ikon checklist (penanda selesai).
/// - `missed` → lingkaran **abu-abu** + ikon jam (penanda terlewat/lampau).
/// - `taken` → titik hijau solid (sedang berjalan / sudah diambil). Namun bila
///   [mutedTaken] (porsi lewat milik pemanggil yang belum selesai dibaca),
///   titik dibuat **abu-abu** alih-alih hijau.
/// - `scheduled` → titik kosong bergaris (belum terjadi).
class _StatusDot extends StatelessWidget {
  final RelayStatus status;

  /// Titik `taken` yang ditampilkan abu-abu alih-alih hijau.
  final bool mutedTaken;

  const _StatusDot({required this.status, this.mutedTaken = false});

  /// Ukuran titik berikon (done/missed) — cukup lega agar ikon di dalamnya
  /// tidak terpotong, tetap ramping di rel.
  static const double _markedSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    switch (status) {
      case RelayStatus.done:
        return _marked(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.chart, colors.accentDeep],
          ),
          icon: LucideIcons.check,
        );
      case RelayStatus.missed:
        return _marked(color: colors.faint, icon: LucideIcons.clock);
      case RelayStatus.taken:
        return _plain(
          filled: true,
          color: mutedTaken ? colors.faint : colors.accent,
        );
      case RelayStatus.scheduled:
        return _plain(filled: false, color: colors.edge);
    }
  }

  /// Titik berikon: lingkaran terisi (gradien atau warna datar) + ikon putih.
  Widget _marked({
    LinearGradient? gradient,
    Color? color,
    required IconData icon,
  }) {
    return _centered(
      _markedSize,
      Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: gradient,
          color: color,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 10.0, color: Colors.white),
      ),
    );
  }

  /// Titik polos (tanpa ikon): terisi warna atau kosong bergaris.
  Widget _plain({required bool filled, required Color color}) {
    return _centered(
      _dotSize,
      Container(
        decoration: BoxDecoration(
          color: filled ? color : Colors.transparent,
          shape: BoxShape.circle,
          border: filled ? null : Border.all(color: color, width: 1.5),
        ),
      ),
    );
  }

  /// Menempatkan [child] (berukuran [size]) dengan pusat tepat di `_railX` &
  /// `_dotCenterY`.
  Widget _centered(double size, Widget child) {
    return Positioned(
      top: _dotCenterY - size / 2,
      left: _railX - size / 2,
      width: size,
      height: size,
      child: child,
    );
  }
}

/// Penanda kecil "Milikmu" di samping jam.
class _MineChip extends StatelessWidget {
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
        context.l10n.khatamGroupYours,
        style: typography.caption.copyWith(
          color: colors.accent,
          fontWeight: FontWeight.w600,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

/// Tombol ambil inline: garis, ramping, hanya selebar isinya.
class _TakeInline extends StatelessWidget {
  final VoidCallback onTake;

  const _TakeInline({required this.onTake});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return OutlinedButton(
      onPressed: onTake,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.ink,
        minimumSize: const Size(0, 38.0),
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        side: BorderSide(color: colors.edge, width: 1.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.hand, size: 15.0, color: colors.ink),
          const SizedBox(width: 7.0),
          Text(
            context.l10n.khatamGroupTakeTurn,
            style: typography.body.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Nama surah dalam aksara Arab untuk baris timeline.
///
/// Disajikan sebagai tipografi Arab (font khusus + arah kanan-ke-kiri), bukan
/// teks latin berbaur — sentuhan Qurani yang tenang di ujung baris.
class _BoardArabicSurah extends StatelessWidget {
  final int? surah;

  const _BoardArabicSurah({required this.surah});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final name = _surahArabicOf(surah);
    if (name == null || name.isEmpty) return const SizedBox.shrink();

    return Text(
      name,
      textDirection: TextDirection.rtl,
      style: typography.arabic.copyWith(
        color: colors.muted,
        fontSize: 15.0,
        fontWeight: FontWeight.w600,
        height: 1.0,
      ),
    );
  }
}

/// Nama surah Arab dari nomor surah, bila valid.
String? _surahArabicOf(int? surah) {
  if (surah == null || surah < 1 || surah > quranSurahs.length) return null;
  return quranSurahs[surah - 1].arabicName;
}
