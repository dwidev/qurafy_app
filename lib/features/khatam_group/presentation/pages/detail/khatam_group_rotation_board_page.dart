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
import '../../bloc/rotation_board/group_rotation_board_bloc.dart';
import '../../widgets/group_member_avatar.dart';
import '../../widgets/group_regenerate_button.dart';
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

  /// Pemanggil adalah host — menampilkan tombol "Susun ulang" + ikon info.
  final bool isHost;

  const KhatamGroupRotationBoardPage({
    super.key,
    required this.groupId,
    this.isHost = false,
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
      child: _RotationBoardView(isHost: isHost),
    );
  }
}

class _RotationBoardView extends StatefulWidget {
  final bool isHost;

  const _RotationBoardView({required this.isHost});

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
        final message = state.error ?? state.message;
        if (message == null || message.isEmpty) return;
        QfSnackBar.show(context, message);
      },
      child: Scaffold(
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
            'Papan giliran',
            style: typography.heading.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w600,
              fontSize: 18.0,
            ),
          ),
          actions: [
            if (widget.isHost) ...[
              BlocBuilder<GroupRotationBoardBloc, GroupRotationBoardState>(
                builder: (context, state) {
                  // Tanpa bagian terbuka, menyusun ulang tak ada gunanya —
                  // tombol tidak perlu ditampilkan sama sekali.
                  if (state.hasOpenRelaySlots) {
                    return const SizedBox.shrink();
                  }
                  return Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          LucideIcons.info,
                          size: 18.0,
                          color: colors.faint,
                        ),
                        tooltip: 'Info bagian terbuka',
                        onPressed: () => showOpenRelayInfo(context),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          right: QurafySpacing.space3,
                          left: 2.0,
                        ),
                        child: Center(
                          child: RegenerateButton(
                            loading: state.isRegenerating,
                            height: 32.0,
                            onTap: () => _confirmRegenerate(context),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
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
                  child: _BoardSummary(board: board),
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
      title: 'Susun ulang papan?',
      message:
          'Seluruh bagian terbuka untuk hari esok akan dibagikan ke anggota '
          'aktif. Bagian hari ini dan yang sudah selesai tidak berubah.',
      confirmLabel: 'Susun ulang',
      cancelLabel: 'Batal',
    );
    if (confirmed != true || !context.mounted) return;
    context.read<GroupRotationBoardBloc>().add(const RegenerateBoard());
  }

  void _take(BuildContext context, KhatamRelaySlot slot) {
    context.read<GroupRotationBoardBloc>().add(TakeRelaySlotFromBoard(slot.id));
    QfSnackBar.success(context, 'Giliran diambil. Sekarang milikmu.');
  }
}

/// Ringkasan tenang di atas papan: berapa porsi dan berapa yang masih terbuka.
class _BoardSummary extends StatelessWidget {
  final KhatamRelayBoard board;

  const _BoardSummary({required this.board});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${board.total} bagian · ${board.doneCount} selesai',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 19.0,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          board.openCount == 0
              ? 'Semua bagian sudah ada pemegangnya.'
              : '${board.openCount} bagian masih terbuka untuk diambil.',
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

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agt',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final now = DateTime.now();
    final date = day.date;
    final diff = calendarDaysBetween(date, now);

    final String primary;
    if (diff == 0) {
      primary = 'Hari ini';
    } else if (diff == 1) {
      primary = 'Besok';
    } else {
      primary = 'Hari ${day.slots.first.dayNumber}';
    }
    final dateLabel = '${date.day} ${_months[date.month - 1]}';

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
            '${day.slots.length} bagian',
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
            'Tuntas',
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
                          _isMine ? 'Milikmu' : slot.holderLabel,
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
  final bool isOnly;
  final bool showAbove;
  final bool showBelow;

  const _RailSegment({
    required this.status,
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
        _StatusDot(status: status),
      ],
    );
  }
}

/// Titik status pada rel waktu.
///
/// - `done` → lingkaran **gradien hijau** + ikon checklist (penanda selesai).
/// - `missed` → lingkaran **abu-abu** + ikon jam (penanda terlewat/lampau).
/// - `taken` → titik hijau solid (sedang berjalan / sudah diambil).
/// - `scheduled` → titik kosong bergaris (belum terjadi).
class _StatusDot extends StatelessWidget {
  final RelayStatus status;

  const _StatusDot({required this.status});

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
        return _plain(filled: true, color: colors.accent);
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
        'Milikmu',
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
            'Ambil giliran ini',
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
