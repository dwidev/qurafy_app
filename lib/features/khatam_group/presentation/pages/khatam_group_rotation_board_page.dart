import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/data/quran_data.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/khatam_relay_slot.dart';
import '../bloc/group_detail/group_detail_bloc.dart';
import '../bloc/rotation_board/group_rotation_board_bloc.dart';
import '../widgets/group_member_avatar.dart';

/// Gutter kiri–kanan seluruh halaman. Lega supaya baris timeline tidak menempel
/// ke tepi layar.
const double _gutter = QurafySpacing.space6 + 4.0;

/// Rel waktu: satu garis tegak per grup hari. Pusat garis (_railX) dijaga sama
/// dengan pusat titik status, jadi titik duduk pas di atas garisnya.
const double _railWidth = 1.5;
const double _railX = 5.5;

const double _dotSize = 11.0;
const double _dotRadius = _dotSize / 2;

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

  const KhatamGroupRotationBoardPage({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // Papan giliran berpaginasi dari BLoC khusus.
        BlocProvider(
          create: (_) =>
              GetIt.I<GroupRotationBoardBloc>(param1: groupId)
                ..add(const LoadRelaySlots()),
        ),
        // Anggota (untuk nama pemegang & avatar) tetap dari detail grup.
        BlocProvider(
          create: (_) =>
              GetIt.I<GroupDetailBloc>(param1: groupId)
                ..add(const LoadGroupDetail()),
        ),
      ],
      child: const _RotationBoardView(),
    );
  }
}

class _RotationBoardView extends StatelessWidget {
  const _RotationBoardView();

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
          'Papan giliran',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<GroupDetailBloc, GroupDetailState>(
        builder: (context, detailState) {
          final members = detailState.members;
          return BlocBuilder<GroupRotationBoardBloc, GroupRotationBoardState>(
            builder: (context, state) {
              if (state.isLoading) {
                return Center(
                  child: CircularProgressIndicator(color: colors.accent),
                );
              }

              final slots = state.slots;
              final days = _groupedByDay(slots);
              final myName = _myName(members);

              return ListView(
                padding: EdgeInsets.only(
                  top: QurafySpacing.space4,
                  bottom: QurafySpacing.space8,
                ),
                children: [
                  // Ringkasan tenang di atas: jumlah porsi & yang masih terbuka.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _gutter),
                    child: _BoardSummary(
                      slots: slots,
                      openCount: slots.where((s) => s.isOpenForRelay).length,
                    ),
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
                      members: members,
                      myName: myName,
                      onTake: (slot) => _take(context, slot),
                    ),
                    if (d < days.length - 1)
                      const SizedBox(height: QurafySpacing.space5),
                  ],
                  // Muat halaman berikutnya bila papan masih panjang.
                  if (state.hasNextPage) ...[
                    const SizedBox(height: QurafySpacing.space5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _gutter),
                      child: Center(
                        child: state.isLoadingMore
                            ? CircularProgressIndicator(color: colors.accent)
                            : TextButton(
                                onPressed: () => context
                                    .read<GroupRotationBoardBloc>()
                                    .add(const LoadMoreRelaySlots()),
                                child: const Text('Muat lebih banyak'),
                              ),
                      ),
                    ),
                  ],
                  const SizedBox(height: QurafySpacing.space2),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _take(BuildContext context, KhatamRelaySlot slot) {
    context.read<GroupRotationBoardBloc>().add(TakeRelaySlotFromBoard(slot.id));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Giliran diambil. Sekarang milikmu.')),
    );
  }

  /// Nama anggota yang sedang login (`isMe`), untuk menandai porsi milik sendiri.
  static String? _myName(List<KhatamGroupMember> members) {
    for (final member in members) {
      if (member.isMe) return member.name;
    }
    return null;
  }

  /// Mengelompokkan porsi per hari, urut waktu. Urutan hari mengikuti urutan
  /// kemunculan papan (sudah urut), bukan nama tanggal.
  static List<_DayGroup> _groupedByDay(List<KhatamRelaySlot> slots) {
    final groups = <_DayGroup>[];
    for (final slot in slots) {
      final key = DateTime(slot.date.year, slot.date.month, slot.date.day);
      if (groups.isNotEmpty && _sameDay(groups.last.date, key)) {
        groups.last.slots.add(slot);
      } else {
        groups.add(_DayGroup(date: key, slots: [slot]));
      }
    }
    return groups;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Satu hari pada timeline: tanggal + porsi-porsinya.
class _DayGroup {
  final DateTime date;
  final List<KhatamRelaySlot> slots;

  _DayGroup({required this.date, required this.slots});
}

/// Ringkasan tenang di atas papan: berapa porsi dan berapa yang masih terbuka.
class _BoardSummary extends StatelessWidget {
  final List<KhatamRelaySlot> slots;
  final int openCount;

  const _BoardSummary({required this.slots, required this.openCount});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final total = slots.length;
    final done = slots.where((s) => s.status == RelayStatus.done).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$total bagian · $done selesai',
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 19.0,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          openCount == 0
              ? 'Semua bagian sudah ada pemegangnya.'
              : '$openCount bagian masih terbuka untuk diambil.',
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
  final _DayGroup day;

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
    final today = DateTime(now.year, now.month, now.day);
    final date = day.date;
    final diff = date.difference(today).inDays;

    final String primary;
    if (diff == 0) {
      primary = 'Hari ini';
    } else if (diff == 1) {
      primary = 'Besok';
    } else {
      primary = 'Hari ${day.slots.first.dayNumber}';
    }
    final dateLabel = '${date.day} ${_months[date.month - 1]}';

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
        const Spacer(),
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
  final List<KhatamGroupMember> members;
  final String? myName;
  final ValueChanged<KhatamRelaySlot> onTake;

  const _DayTrack({
    required this.slots,
    required this.members,
    required this.myName,
    required this.onTake,
  });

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
              members: members,
              myName: myName,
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
  final List<KhatamGroupMember> members;
  final String? myName;
  final bool isFirst;
  final bool isLast;
  final VoidCallback? onTake;

  const _TimelineRow({
    required this.slot,
    required this.members,
    required this.myName,
    required this.isFirst,
    required this.isLast,
    this.onTake,
  });

  KhatamGroupMember? get _holder {
    if (slot.isHidden) return null;
    final name = slot.holderName;
    if (name == null || name.isEmpty) return null;
    for (final member in members) {
      if (member.name == name) return member;
    }
    return null;
  }

  bool get _isMine =>
      myName != null && !slot.isHidden && slot.holderName == myName;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final holder = _holder;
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
                  const SizedBox(height: 2.0),
                  // Baris 1: jam + (khusus) label "milikku" · nama surah Arab.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        startTime,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.0,
                        ),
                      ),
                      if (_isMine) ...[const SizedBox(width: 8.0), _MineChip()],
                      const Spacer(),
                      _BoardArabicSurah(surah: slot.start?.surah),
                    ],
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
                        GroupMemberAvatar(
                          member: holder,
                          size: 18.0,
                          showRing: false,
                        )
                      else
                        Icon(
                          slot.isHidden
                              ? LucideIcons.eyeOff
                              : LucideIcons.userRound,
                          size: 13.0,
                          color: colors.faint,
                        ),
                      const SizedBox(width: 6.0),
                      Expanded(
                        child: Text(
                          _isMine ? 'Milikmu' : holderLabelFor(slot),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      _StatusLabel(status: slot.status),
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

/// Label pemegang porsi. "Kamu" diringkas jadi "Milikmu" agar baris lebih akrab.
String holderLabelFor(KhatamRelaySlot slot) {
  if (slot.isHidden) return 'Tersembunyi';
  final name = slot.holderName;
  if (name == null || name.isEmpty) return 'Belum dipegang';
  return name;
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
    final isDone = status == RelayStatus.done;
    final isRunning = status == RelayStatus.running;
    final isMissed = status == RelayStatus.missed;
    final filled = isDone || isRunning || isMissed;

    final dotColor = isDone || isRunning
        ? colors.accent
        : isMissed
        ? colors.faint
        : colors.edge;

    return Stack(
      children: [
        // Garis atas: dari tepi atas baris turun ke pusat titik.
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
        Positioned(
          top: _dotCenterY - _dotRadius,
          left: _railX - _dotRadius,
          child: Container(
            width: _dotSize,
            height: _dotSize,
            decoration: BoxDecoration(
              color: filled ? dotColor : Colors.transparent,
              shape: BoxShape.circle,
              border: filled ? null : Border.all(color: dotColor, width: 1.5),
            ),
          ),
        ),
      ],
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

/// Label status tenang di kanan baris. "Selesai" satu-satunya beraksen.
class _StatusLabel extends StatelessWidget {
  final RelayStatus status;

  const _StatusLabel({required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Terjadwal tidak perlu label — jamnya sudah cukup. Berjalan & selesai
    // pantas ditandai; terlewat tenang.
    if (status == RelayStatus.scheduled) return const SizedBox.shrink();

    final isDone = status == RelayStatus.done;
    return Text(
      status.label,
      style: typography.caption.copyWith(
        color: isDone ? colors.accent : colors.faint,
        fontSize: 11.5,
        fontWeight: isDone ? FontWeight.w600 : FontWeight.w500,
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
