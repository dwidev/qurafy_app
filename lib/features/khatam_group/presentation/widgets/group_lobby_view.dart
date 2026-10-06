import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/group_detail/group_detail_bloc.dart';
import '../bloc/manage_invite/manage_invite_bloc.dart';
import 'group_member_avatar.dart';

/// Ruang tunggu (lobby) grup yang belum dimulai — `docs` §6 (papan kosong).
///
/// Muncul setelah host membuat grup dan sebelum menekan **Start**. Susunannya
/// mengikuti satu ide: **undangan adalah hal utama**. Satu kartu terangkat
/// memuat nama grup, QR, tautan, dan kode unik menempel di dalamnya; di
/// bawahnya satu baris kehadiran (avatar bertumpuk) dan satu tombol Start.
/// Untuk anggota, kartu undangan tidak ada — yang tersisa hanya kehadiran dan
/// satu baris "menunggu host".
class GroupLobbyView extends StatelessWidget {
  /// Id grup — dipakai untuk membaca detail & kelola undangan.
  final String groupId;

  /// Dipanggil saat host menekan Start, setelah bloc menandai grup berjalan.
  final VoidCallback? onStarted;

  /// Tombol opsional di kiri judul — mis. "kembali" pada rute tautan langsung.
  final Widget? headerLeading;

  const GroupLobbyView({
    super.key,
    required this.groupId,
    this.onStarted,
    this.headerLeading,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GroupDetailBloc, GroupDetailState>(
      builder: (context, state) {
        final group = state.group;
        if (state.isLoading || group == null) {
          return const _LobbyLoading();
        }
        return _LobbyBody(
          group: group,
          members: state.members,
          onStarted: onStarted,
          headerLeading: headerLeading,
        );
      },
    );
  }
}

class _LobbyBody extends StatelessWidget {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;
  final VoidCallback? onStarted;
  final Widget? headerLeading;

  const _LobbyBody({
    required this.group,
    required this.members,
    this.onStarted,
    this.headerLeading,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isHost = group.isHost;

    // Host selalu di depan.
    final ordered = [...members]
      ..sort((a, b) => (a.isHost ? 0 : 1).compareTo(b.isHost ? 0 : 1));

    return Container(
      color: colors.paper,
      // Satu layar penuh: isi dibagi lewat Spacer, tanpa gulir.
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space3,
            QurafySpacing.space5,
            QurafySpacing.space5 + MediaQuery.paddingOf(context).bottom,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Layar pendek: rapatkan kepala & sembunyikan catatan panjang,
              // supaya semuanya tetap muat tanpa gulir.
              final compact = constraints.maxHeight < 720.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(group: group, leading: headerLeading),

                  if (isHost) ...[
                    const Spacer(),
                    _PresenceBar(members: ordered),
                    const SizedBox(height: QurafySpacing.space4),
                    // Kode & tautan undangan berasal dari ManageInviteBloc —
                    // satu-satunya sumber undangan yang nyata.
                    BlocProvider(
                      create: (_) =>
                          GetIt.I<ManageInviteBloc>(param1: group.id)
                            ..add(const LoadInvite()),
                      child: BlocBuilder<ManageInviteBloc, ManageInviteState>(
                        builder: (context, inviteState) {
                          final invite = inviteState.invite;
                          return GroupInviteHero(
                            group: group,
                            compact: compact,
                            code: invite?.code,
                            link: invite?.inviteLink,
                            inviteClosed: inviteState.isClosed,
                          );
                        },
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: QurafySpacing.space3),
                      Text(
                        'Bagikan QR, tautan, atau kode di atas. Anggota lain '
                        'bisa menyusul kapan saja — grup tetap bisa dimulai '
                        'lebih dulu.',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 11.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const Spacer(),
                    _StartBlock(
                      onStart: () {
                        context.read<GroupDetailBloc>().add(const StartGroup());
                        onStarted?.call();
                      },
                    ),
                  ] else ...[
                    const Spacer(),
                    // Anggota menunggu: satu permukaan terangkat yang sejajar
                    // dengan kartu undangan host — isinya orang-orangnya dan
                    // baris tunggu, bukan tabel berjudul.
                    _MemberHero(
                      group: group,
                      members: ordered,
                      compact: compact,
                    ),
                    const Spacer(),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Kepala ruang tunggu: label + nama grup + meta mode/target.
class _Header extends StatelessWidget {
  final KhatamGroup group;
  final Widget? leading;

  const _Header({required this.group, this.leading});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 8.0)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RUANG TUNGGU',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 10.0,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                group.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 24.0,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6.0),
              Row(
                children: [
                  Icon(
                    group.mode == KhatamGroupMode.estafet
                        ? LucideIcons.repeat2
                        : LucideIcons.usersRound,
                    size: 14.0,
                    color: colors.muted,
                  ),
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      '${group.mode.label} · target '
                      '${_formatDate(group.targetDate)}',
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
            ],
          ),
        ),
      ],
    );
  }
}

/// Kartu undangan — satu permukaan terangkat yang memimpin layar.
///
/// QR duduk di atas petak putih dengan bayangan lembut, kode unik langsung di
/// bawahnya sebagai teks besar (bukan chip berkotak), lalu satu tombol salin
/// yang tenang. Ditambah baris **tautan undangan** yang bisa disalin, supaya
/// host punya tiga cara berbagi: QR, tautan, atau kode.
///
/// Dipakai dua tempat: ruang tunggu host dan layar "Kelola undangan". Karena
/// itu kelasnya publik — isinya harus tetap mandiri, tanpa bergantung pada
/// Cubit mana pun.
class GroupInviteHero extends StatelessWidget {
  final KhatamGroup group;

  /// Layar pendek: rapatkan padding & sembunyikan subjudul agar muat.
  final bool compact;

  /// Undangan sudah ditutup: QR/kode/tautan tetap tampil tapi diredupkan dan
  /// diberi label supaya jelas tak lagi berfungsi. Dipakai layar Kelola
  /// undangan setelah host menekan "Stop undangan".
  final bool inviteClosed;

  /// Kode undangan dari server (`GRP-XXXX-XXXX`). `null` selama belum termuat —
  /// placeholder ditampilkan alih-alih kode karangan.
  final String? code;

  /// Tautan undangan dari server. `null` selama belum termuat.
  final String? link;

  const GroupInviteHero({
    super.key,
    required this.group,
    this.compact = false,
    this.inviteClosed = false,
    this.code,
    this.link,
  });

  /// Kode undangan yang ditampilkan, atau placeholder netral bila belum ada.
  ///
  /// Kode nyata berasal dari server (`ManageInviteBloc`); placeholder dipakai
  /// hanya selama pemuatan agar kartu tidak menampilkan kode karangan.
  String get _code => code ?? 'GRP-••••-••••';

  /// Tautan singkat yang ditampilkan dan dikodekan ke QR. Sengaja pendek agar
  /// rapi dan mudah dibaca ulang; tetap menyalin tautan penuh saat ditekan.
  String get _shortLink {
    if (link != null && link!.isNotEmpty) return link!;
    final raw = code;
    if (raw != null && raw.length > 4) {
      return 'qurafy.app/g/${raw.substring(4)}';
    }
    return 'qurafy.app/g/••••••';
  }

  /// Tautan penuh (versi panjang) yang disalin ke clipboard.
  String get _link {
    if (link != null && link!.isNotEmpty) return link!;
    final raw = code;
    if (raw != null && raw.isNotEmpty) return 'https://qurafy.app/join/$raw';
    return 'https://qurafy.app/join/';
  }

  /// Ukuran petak QR. Menyusut satu langkah di layar pendek agar tetap muat
  /// tanpa gulir, tapi tidak pernah lebih kecil dari yang masih terbaca.
  double get qrSize => compact ? 156.0 : 196.0;

  Future<void> _copy(BuildContext context, String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.fromLTRB(18.0, 14.0, 18.0, 14.0)
          : const EdgeInsets.fromLTRB(20.0, 22.0, 20.0, 18.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(
          color: inviteClosed ? colors.edgeSoft : colors.edge,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Undang anggota',
            style: typography.heading.copyWith(
              color: inviteClosed ? colors.faint : colors.ink,
              fontSize: 16.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!compact) ...[
            const SizedBox(height: 5.0),
            Text(
              inviteClosed
                  ? 'Undangan ditutup — anggota baru tak bisa bergabung lagi.'
                  : 'Minta mereka memindai QR ini.',
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: inviteClosed ? colors.faint : colors.muted,
                fontSize: 12.5,
              ),
            ),
          ],
          SizedBox(height: compact ? 10.0 : QurafySpacing.space4),

          // Konten yang bisa "nonaktif": QR, kode, dan tautan diredupkan
          // bersama saat undangan ditutup.
          Opacity(
            opacity: inviteClosed ? 0.4 : 1.0,
            child: IgnorePointer(
              ignoring: inviteClosed,
              child: Column(
                children: [
                  // QR mengapung: petak putih, sudut membulat, bayangan lembut.
                  // Ukuran tetap (tangga: 176 penuh, 150 saat layar pendek)
                  // supaya selalu bisa dipindai.
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: qrSize,
                        height: qrSize,
                        padding: const EdgeInsets.all(12.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18.0),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: _shortLink,
                          version: QrVersions.auto,
                          gapless: true,
                          backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Color(0xFF0A0A0A),
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Color(0xFF0A0A0A),
                          ),
                        ),
                      ),
                      if (inviteClosed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 8.0,
                          ),
                          decoration: BoxDecoration(
                            color: colors.ink,
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.ban,
                                size: 14.0,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6.0),
                              Text(
                                'Undangan ditutup',
                                style: typography.caption.copyWith(
                                  color: Colors.white,
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  SizedBox(height: compact ? 10.0 : QurafySpacing.space4),

                  // Kode unik — teks besar di tengah, ikon salin di kanan.
                  GestureDetector(
                    onTap: () => _copy(context, _code, 'Kode disalin.'),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _code,
                              maxLines: 1,
                              style: typography.heading.copyWith(
                                color: colors.ink,
                                fontSize: 22.0,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 3.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        Icon(LucideIcons.copy, size: 15.0, color: colors.muted),
                      ],
                    ),
                  ),

                  SizedBox(height: compact ? 8.0 : 12.0),

                  // Tautan singkat — hijau, seluruh baris menyalin tautan asli.
                  GestureDetector(
                    onTap: () => _copy(context, _link, 'Tautan disalin.'),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.link,
                          size: 14.0,
                          color: colors.accent,
                        ),
                        const SizedBox(width: 6.0),
                        Flexible(
                          child: Text(
                            _shortLink,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.copyWith(
                              color: colors.accent,
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor: colors.accent.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris kehadiran: avatar bertumpuk + jumlah yang sudah bergabung.
///
/// Tumpukan dibatasi [maxVisible] avatar; sisanya diringkas jadi badge **+N**
/// yang **ikut menumpuk** dengan langkah `overlap` yang sama seperti avatar
/// lain, sehingga menyatu di ujung barisan alih-alih berdiri terpisah.
class _PresenceBar extends StatelessWidget {
  final List<KhatamGroupMember> members;

  /// Jumlah avatar yang tampil sebelum diringkas jadi badge **+N**.
  static const int maxVisible = 5;

  const _PresenceBar({required this.members});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    const avatarSize = 34.0;
    const overlap = 18.0;

    final visible = members.take(maxVisible).toList();
    final hiddenCount = members.length - visible.length;

    // Badge +N menempati langkah tumpukan berikutnya (langkah yang sama dengan
    // avatar), jadi ia menimpa avatar terakhir seperti anggota lain.
    final stackCount = visible.length + (hiddenCount > 0 ? 1 : 0);
    final stackWidth = stackCount == 0
        ? 0.0
        : overlap * (stackCount - 1) + avatarSize;

    return Row(
      children: [
        SizedBox(
          height: avatarSize,
          width: stackWidth,
          child: Stack(
            children: [
              for (var i = 0; i < visible.length; i++)
                Positioned(
                  left: i * overlap,
                  child: GroupMemberAvatar(
                    member: visible[i],
                    size: avatarSize,
                    showRing: true,
                    ringColor: colors.paper,
                  ),
                ),
              if (hiddenCount > 0)
                Positioned(
                  left: visible.length * overlap,
                  child: GroupMoreBadge(
                    count: hiddenCount,
                    size: avatarSize,
                    ringColor: colors.paper,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Text(
            members.length <= 1
                ? 'Belum ada yang bergabung'
                : '${members.length} sudah bergabung',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Blok Start host: satu tombol besar (gelap, bukan hijau) + catatan tenang.
class _StartBlock extends StatelessWidget {
  final VoidCallback onStart;

  const _StartBlock({required this.onStart});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: QfButton(
            onPressed: onStart,
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            icon: LucideIcons.play,
            label: 'Mulai grup sekarang',
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        Text(
          'Giliran dibagi otomatis begitu grup dimulai.',
          textAlign: TextAlign.center,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }
}

/// Ruang tunggu sisi anggota — satu permukaan terangkat.
///
/// Sejajar dengan kartu undangan host: satu kartu putih dengan bayangan lembut
/// sebagai jangkar visual. Isinya urut: deret avatar bernama (host bermahkota),
/// ringkasan "yang akan berjalan" (mode, target bacaan, tenggat) supaya anggota
/// tahu apa yang menanti begitu host menekan Start, pemisah tipis, lalu baris
/// tunggu berdenyut.
class _MemberHero extends StatefulWidget {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;

  /// Layar pendek: ringkas blok info jadi satu baris agar tetap muat tanpa
  /// gulir, tanpa menghilangkan informasi.
  final bool compact;

  const _MemberHero({
    required this.group,
    required this.members,
    this.compact = false,
  });

  @override
  State<_MemberHero> createState() => _MemberHeroState();
}

class _MemberHeroState extends State<_MemberHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Opasitas titik ke-[i] mengikuti fase gelombang agar tampak berdenyut.
  double _dotOpacity(int i) {
    final t = (_controller.value * 3.0 - i) % 3.0;
    final wave = t < 1.0 ? t : (t < 2.0 ? 1.0 : 3.0 - t);
    return 0.3 + wave * 0.7;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final members = widget.members;
    final group = widget.group;

    // Target bacaan: porsi di mode estafet baru dibagi saat grup dimulai, jadi
    // ruang tunggu cukup menyebut "khatam penuh" sampai rentangnya diketahui.
    // `KhatamGroup.targetRange` sudah dihapus dari entitas; tak ada sumber
    // rentang lain di state ini.
    const target = 'Khatam 30 juz penuh';
    final days = group.daysRemaining;
    final compact = widget.compact;
    final modeIcon = group.mode == KhatamGroupMode.estafet
        ? LucideIcons.repeat2
        : LucideIcons.usersRound;

    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 16.0)
          : const EdgeInsets.fromLTRB(20.0, 22.0, 20.0, 20.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Eyebrow: kalimat biasa, bukan label kapital khas-template.
          Text(
            '${members.length} orang sudah di sini',
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: compact ? 14.0 : 15.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: compact ? 12.0 : QurafySpacing.space4),

          // Deret avatar bernama — bisa menggulir mendatar bila banyak.
          SizedBox(
            height: compact ? 70.0 : 82.0,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              physics: members.length > 4
                  ? null
                  : const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: QurafySpacing.space3),
              itemBuilder: (_, i) =>
                  _MemberChip(member: members[i], compact: compact),
            ),
          ),

          SizedBox(height: compact ? 12.0 : 18.0),
          Container(height: 1.0, color: colors.edge),
          SizedBox(height: compact ? 12.0 : 16.0),

          // Ringkasan grup: apa yang berjalan setelah Start, supaya anggota
          // tahu bentuk kegiatannya — bukan cuma "tunggu". Di layar pendek
          // diringkas jadi satu baris agar tetap muat tanpa gulir.
          if (compact)
            _CompactInfo(
              modeIcon: modeIcon,
              modeLabel: group.mode.label,
              target: target,
              days: days,
              targetDate: group.targetDate,
            )
          else ...[
            _InfoRow(
              icon: modeIcon,
              label: group.mode.label,
              value: group.mode.description,
            ),
            const SizedBox(height: 11.0),
            _InfoRow(
              icon: LucideIcons.bookOpenText,
              label: 'Target bacaan',
              value: target,
            ),
            const SizedBox(height: 11.0),
            _InfoRow(
              icon: LucideIcons.calendarDays,
              label: 'Tenggat',
              value: _deadline(group.targetDate, days),
            ),
          ],

          SizedBox(height: compact ? 12.0 : 18.0),
          Container(height: 1.0, color: colors.edge),
          SizedBox(height: compact ? 12.0 : 18.0),

          // Baris tunggu berdenyut — hidup, tapi tenang.
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 5.0),
                  Opacity(
                    opacity: _dotOpacity(i),
                    child: Container(
                      width: 6.0,
                      height: 6.0,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: compact ? 8.0 : QurafySpacing.space3),
          Text(
            'Menunggu host memulai grup',
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            'Halaman grup terbuka sendiri begitu dimulai.',
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu baris ringkasan: ikon · label kecil · nilai. Dipakai anggota yang
/// menunggu untuk melihat bentuk grup (mode, target bacaan, tenggat).
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15.0, color: colors.accent),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.0,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 1.0),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.body,
                  fontSize: 13.0,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ringkasan padat untuk layar pendek: mode · target bacaan · tenggat dalam
/// dua baris, tetap membawa seluruh informasi tanpa memakan tinggi.
class _CompactInfo extends StatelessWidget {
  final IconData modeIcon;
  final String modeLabel;
  final String target;
  final int days;
  final DateTime targetDate;

  const _CompactInfo({
    required this.modeIcon,
    required this.modeLabel,
    required this.target,
    required this.days,
    required this.targetDate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final valueStyle = typography.body.copyWith(
      color: colors.body,
      fontSize: 12.5,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(modeIcon, size: 14.0, color: colors.accent),
            const SizedBox(width: 6.0),
            Flexible(
              child: Text(
                modeLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
            const SizedBox(width: 10.0),
            Icon(LucideIcons.bookOpenText, size: 14.0, color: colors.accent),
            const SizedBox(width: 6.0),
            Flexible(
              child: Text(
                target,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7.0),
        Row(
          children: [
            Icon(LucideIcons.calendarDays, size: 14.0, color: colors.accent),
            const SizedBox(width: 6.0),
            Flexible(
              child: Text(
                _deadline(targetDate, days),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Satu orang di ruang tunggu: avatar besar + nama, host bermahkota.
class _MemberChip extends StatelessWidget {
  final KhatamGroupMember member;
  final bool compact;

  const _MemberChip({required this.member, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isHost = member.isHost;
    final size = compact ? 44.0 : 52.0;

    return SizedBox(
      width: compact ? 54.0 : 60.0,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GroupMemberAvatar(member: member, size: size),
              if (isHost)
                Positioned(
                  right: -2.0,
                  bottom: -2.0,
                  child: Container(
                    padding: const EdgeInsets.all(3.0),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.surface, width: 2.0),
                    ),
                    child: const Icon(
                      LucideIcons.crown,
                      size: 10.0,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            member.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(
              color: isHost ? colors.ink : colors.body,
              fontSize: 11.5,
              fontWeight: isHost ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka lobi saat data sedang dimuat.
class _LobbyLoading extends StatelessWidget {
  const _LobbyLoading();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget block(double height, double radius) => Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Container(
      color: colors.paper,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space4,
            QurafySpacing.space5,
            QurafySpacing.space5 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              block(22.0, 6.0),
              const SizedBox(height: QurafySpacing.space4),
              block(120.0, 12.0),
              const Spacer(),
              block(34.0, 17.0),
              const SizedBox(height: QurafySpacing.space5),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(24.0),
                  ),
                ),
              ),
              const Spacer(),
              block(48.0, 12.0),
            ],
          ),
        ),
      ),
    );
  }
}

const _indonesianMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _formatDate(DateTime date) =>
    '${date.day} ${_indonesianMonths[date.month - 1]} ${date.year}';

/// "4 Nov 2026 · 21 hari lagi", atau "Hari ini" bila tinggal nol.
String _deadline(DateTime targetDate, int days) =>
    days == 0 ? 'Hari ini' : '${_formatDate(targetDate)} · $days hari lagi';
