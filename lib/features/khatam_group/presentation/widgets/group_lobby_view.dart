import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';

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
class GroupLobbyView extends StatefulWidget {
  /// Id grup — dipakai untuk membaca detail & kelola undangan.
  final String groupId;

  /// Dipanggil saat host menekan Start, setelah bloc menandai grup berjalan.
  final VoidCallback? onStarted;

  /// Dipanggil saat host **membatalkan** grup (hapus permanen) dari lobby, agar
  /// penampung bisa keluar dari ruang tunggu.
  final VoidCallback? onGroupDeleted;

  /// Tombol opsional di kiri judul — mis. "kembali" pada rute tautan langsung.
  final Widget? headerLeading;

  const GroupLobbyView({
    super.key,
    required this.groupId,
    this.onStarted,
    this.onGroupDeleted,
    this.headerLeading,
  });

  @override
  State<GroupLobbyView> createState() => _GroupLobbyViewState();
}

class _GroupLobbyViewState extends State<GroupLobbyView> {
  /// Popup pending terakhir yang sudah ditampilkan — agar dialog tak muncul
  /// berulang tiap rebuild. Diisi tanda tangan anggota pending saat dialog
  /// dibuka; direset saat error pending hilang (mis. setelah start paksa).
  String? _shownPendingSignature;

  /// Apakah dialog sedang terbuka (mencegah dua dialog bertumpuk).
  bool _dialogOpen = false;

  /// Menampilkan popup "masih ada anggota pending" bila state membawa galat
  /// `GROUP_MEMBERS_PENDING` yang belum ditangani.
  void _maybeShowPendingDialog(GroupDetailState state) {
    final members = state.members;
    final pending = members.where((m) => m.isPending).toList();

    if (state.errorCode != 'GROUP_MEMBERS_PENDING' || pending.isEmpty) {
      _shownPendingSignature = null;
      return;
    }

    final signature = pending.map((m) => m.id).join(',');
    if (_dialogOpen || signature == _shownPendingSignature) return;

    _shownPendingSignature = signature;
    _dialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showPendingDialog(pending);
    });
  }

  Future<void> _showPendingDialog(List<KhatamGroupMember> pending) async {
    final bloc = context.read<GroupDetailBloc>();
    // Grup berjadwal yang masih terkunci butuh `startNow:true` **dan**
    // `force:true` untuk membatalkan jadwal sekaligus menjatuhkan pending
    // (§3.20.5). Grup biasa cukup `force`.
    final needsStartNow = bloc.state.group?.startsInFuture ?? false;
    final startAnyway = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _PendingMembersDialog(pending: pending),
    );
    _dialogOpen = false;
    if (!mounted) return;
    if (startAnyway == true) {
      // Mulai paksa: server menghapus anggota pending permanen & grup berjalan
      // tanpa mereka (§3.20.5). Error pending lama dibersihkan oleh bloc.
      bloc.add(StartGroup(force: true, startNow: needsStartNow));
    }
  }

  /// Memuat ulang data grup & anggota (ikon refresh di app bar).
  ///
  /// Menembak `LoadGroupDetail` untuk segarkan roster, sekaligus `LoadInvite`
  /// pada blok undangan agar kode/tautan tetap sinkron. Keduanya fail-safe:
  /// kegagalan jaringan hanya memunculkan galat di state, bukan crash.
  void _refresh() {
    if (!mounted) return;
    context.read<GroupDetailBloc>().add(const LoadGroupDetail());
    // Blok undangan di-provide di dalam body (dengan param1 = groupId). Muat
    // ulang bila sudah terdaftar; kalau belum, body yang akan memuatnya.
    if (GetIt.I.isRegistered<ManageInviteBloc>()) {
      GetIt.I<ManageInviteBloc>(param1: widget.groupId).add(const LoadInvite());
    }
  }

  /// Batalkan (hapus permanen) grup dari lobby host.
  ///
  /// Konfirmasi pakai dialog **native per platform** ([QfNativeConfirmDialog]):
  /// iOS memakai action sheet Cupertino, Android memakai `AlertDialog` Material —
  /// aksi destruktif disorot merah. Cukup tombol, **tanpa** ketik kata kunci
  /// seperti dialog hapus di layar detail. Setuju → langsung
  /// `DELETE /groups/{id}?confirm=true` (§3.20.17); listener menutup lobby saat
  /// state menandai [GroupDetailState.deleted].
  Future<void> _cancelGroup() async {
    final group = context.read<GroupDetailBloc>().state.group;
    if (group == null) return;

    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: 'Batalkan grup?',
      message:
          'Grup "${group.name}" akan dihapus permanen untuk semua anggota. '
          'Tindakan ini tidak bisa dibatalkan.',
      confirmLabel: 'Batalkan grup',
      cancelLabel: 'Batal',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    context.read<GroupDetailBloc>().add(const DeleteGroup());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GroupDetailBloc, GroupDetailState>(
      listener: (context, state) {
        // Grup dibatalkan → keluar dari lobby lewat penampung.
        if (state.deleted) {
          if (widget.onGroupDeleted != null) widget.onGroupDeleted!();
          return;
        }
        _maybeShowPendingDialog(state);
      },
      builder: (context, state) {
        final group = state.group;
        if (state.isLoading || group == null) {
          return const _LobbyLoading();
        }
        return _LobbyBody(
          group: group,
          members: state.members,
          startError: state.errorCode == 'GROUP_MEMBERS_PENDING'
              ? state.error
              : null,
          startLockedError: state.errorCode == 'GROUP_START_LOCKED'
              ? state.error
              : null,
          isStarting: state.isActionInProgress,
          onStarted: widget.onStarted,
          onCancelGroup: _cancelGroup,
          headerLeading: widget.headerLeading,
          onRefresh: _refresh,
        );
      },
    );
  }
}

class _LobbyBody extends StatelessWidget {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;

  /// Pesan galat saat start ditolak karena masih ada anggota pending (§3.20.5),
  /// atau `null`. Roster sudah dirapikan [GroupDetailBloc] agar jumlah di sini
  /// akurat.
  final String? startError;

  /// Pesan galat saat start ditolak karena grup berjadwal masih terkunci
  /// (§3.20.5, `409 GROUP_START_LOCKED`), atau `null`.
  final String? startLockedError;

  /// Start sedang berjalan (mencegah ketukan ganda).
  final bool isStarting;

  final VoidCallback? onStarted;
  final Widget? headerLeading;

  /// Membatalkan (hapus permanen) grup — host saja.
  final VoidCallback? onCancelGroup;

  /// Memuat ulang data grup & anggota (ikon refresh di app bar).
  final VoidCallback? onRefresh;

  const _LobbyBody({
    required this.group,
    required this.members,
    this.startError,
    this.startLockedError,
    this.isStarting = false,
    this.onStarted,
    this.onCancelGroup,
    this.headerLeading,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isHost = group.isHost;

    // Host selalu di depan.
    final ordered = KhatamGroupMember.hostsFirst(members);

    if (!isHost) {
      // Anggota menunggu: satu layar penuh tanpa gulir.
      return Container(
        color: colors.paper,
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
                final compact = constraints.maxHeight < 720.0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(
                      group: group,
                      leading: headerLeading,
                      onRefresh: onRefresh,
                    ),
                    const Spacer(),
                    _MemberHero(
                      group: group,
                      // Anggota biasa hanya melihat yang **sudah ACC** —
                      // termasuk dirinya sendiri. Yang masih pending
                      // disembunyikan agar tak ada yang merasa "ditagih".
                      members: ordered
                          .where((m) => !m.isPending)
                          .toList(growable: false),
                      compact: compact,
                    ),
                    const Spacer(),
                  ],
                );
              },
            ),
          ),
        ),
      );
    }

    // Host: satu kolom yang bisa menggulir. Undangan (QR) jadi hal utama di
    // atas, lalu **kesiapan anggota**, lalu tombol Start di ujung.
    return Container(
      color: colors.paper,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space3,
                QurafySpacing.space5,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: _Header(
                  group: group,
                  leading: headerLeading,
                  onRefresh: onRefresh,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space6,
                QurafySpacing.space5,
                0,
              ),
              sliver: SliverToBoxAdapter(
                // Kode & tautan undangan berasal dari ManageInviteBloc —
                // satu-satunya sumber undangan yang nyata.
                child: BlocProvider(
                  create: (_) =>
                      GetIt.I<ManageInviteBloc>(param1: group.id)
                        ..add(const LoadInvite()),
                  child: BlocBuilder<ManageInviteBloc, ManageInviteState>(
                    builder: (context, inviteState) {
                      final invite = inviteState.invite;
                      return GroupInviteHero(
                        group: group,
                        compact: true,
                        code: invite?.code,
                        link: invite?.inviteLink,
                        inviteClosed: inviteState.isClosed,
                      );
                    },
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space5,
                QurafySpacing.space5,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: _ReadinessCard(members: ordered),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space5,
                QurafySpacing.space5,
                QurafySpacing.space5 + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(
                // Grup berjadwal (startDate di masa depan) mulai otomatis.
                // Host tetap punya jalan keluar "Mulai sekarang juga" —
                // `startNow:true` membuka kunci jadwal & menggeser start_date ke
                // hari ini (§3.20.5). Bila masih ada anggota pending, server
                // menjawab `409 GROUP_MEMBERS_PENDING` dan dialog konfirmasi
                // diangkat oleh listener (di sana barulah `force` dipakai).
                child: group.startsInFuture
                    ? _ScheduledStartCard(
                        startDate: group.startDate!,
                        isStarting: isStarting,
                        errorMessage: startLockedError,
                        onStart: () {
                          context.read<GroupDetailBloc>().add(
                            const StartGroup(startNow: true),
                          );
                          onStarted?.call();
                        },
                      )
                    : _StartBlock(
                        pendingCount: ordered.where((m) => m.isPending).length,
                        // Syarat minimum: minimal 1 anggota **lain** yang sudah
                        // ACC. Host sendiri tidak dihitung (§ aturan grup).
                        otherReadyCount: ordered
                            .where((m) => !m.isMe && !m.isPending)
                            .length,
                        errorMessage: startError,
                        isStarting: isStarting,
                        onStart: () {
                          context.read<GroupDetailBloc>().add(
                            const StartGroup(),
                          );
                          onStarted?.call();
                        },
                      ),
              ),
            ),
            // Batalkan grup — host saja. Jalan keluar terakhir di lobby:
            // menghapus grup permanen tanpa lewat layar pengaturan.
            if (group.isHost && onCancelGroup != null)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  QurafySpacing.space5,
                  QurafySpacing.space2,
                  QurafySpacing.space5,
                  QurafySpacing.space6 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverToBoxAdapter(
                  child: _CancelGroupButton(
                    isBusy: isStarting,
                    onTap: onCancelGroup!,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kepala ruang tunggu: label + nama grup + meta mode/target.
class _Header extends StatelessWidget {
  final KhatamGroup group;
  final Widget? leading;

  /// Dipanggil saat ikon refresh ditekan — memuat ulang data grup & anggota.
  final VoidCallback? onRefresh;

  const _Header({required this.group, this.leading, this.onRefresh});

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
        if (onRefresh != null) ...[
          const SizedBox(width: 8.0),
          _HeaderIconButton(
            icon: LucideIcons.refreshCw,
            label: 'Muat ulang',
            onTap: onRefresh!,
          ),
        ],
      ],
    );
  }
}

/// Tombol ikon ringkas di kepala lobby (mis. refresh) — bulat, tenang.
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(100.0),
          child: Container(
            width: 38.0,
            height: 38.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17.0, color: colors.ink),
          ),
        ),
      ),
    );
  }
}

/// Tombol "Batalkan grup" di ujung lobby host.
///
/// Tenang (ghost, tanpa latar) supaya tak bersaing dengan tombol Start, namun
/// jelas destruktif: ikon tempat sampah **dan** teks berwarna merah. Disabling
/// saat aksi berjalan.
class _CancelGroupButton extends StatelessWidget {
  /// Warna merah aksi destruktif — samakan dengan kartu hapus di Detail.
  static const Color _destructive = Color(0xFFEF4444);

  final bool isBusy;
  final VoidCallback onTap;

  const _CancelGroupButton({required this.isBusy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: isBusy ? null : onTap,
        icon: const Icon(LucideIcons.trash2, size: 16.0, color: _destructive),
        label: Text(
          'Batalkan grup',
          style: context.typography.body.copyWith(
            color: _destructive,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Kartu undangan — satu permukaan terangkat yang memimpin layar.
///
/// Tata letak **clean & modern**: header kiri-rata (overline + judul), QR
/// sebagai fokus dengan bingkai sudut (corner tick) gaya pemindai, lalu satu
/// **kode dalam pill salin**, dan baris **tautan undangan** yang tenang.
/// Ketiganya jalur berbagi: QR, kode, tautan.
///
/// Isi QR = kode mentah dari server; tautan ditampilkan/di-copy apa adanya dari
/// `inviteLink` server — mobile tak menyusun tautan.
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

  /// Kode undangan dari server (6 karakter base32, mis. `A2B3C4`). `null`
  /// selama belum termuat — placeholder ditampilkan alih-alih kode karangan.
  final String? code;

  /// Tautan undangan **dari server** (`inviteLink`), dipakai apa adanya untuk
  /// ditampilkan & disalin. `null` selama belum termuat.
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
  String get _code => code ?? '••••••';

  /// Isi QR: **kode undangan mentah** dari server. Mobile tidak menyusun
  /// tautan — pembentukan link adalah tanggung jawab server.
  String get _qrData => code ?? '';

  /// Tautan undangan **dari server**, apa adanya (untuk ditampilkan & disalin).
  /// Mobile tidak pernah merakit tautan sendiri.
  String get _link => link ?? '';

  /// Ukuran petak QR. Menyusut satu langkah di layar pendek agar tetap muat
  /// tanpa gulir, tapi tidak pernah lebih kecil dari yang masih terbaca.
  double get qrSize => compact ? 150.0 : 188.0;

  Future<void> _copy(BuildContext context, String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Buka QR ukuran penuh sebagai halaman overlay transparan.
  void _openFullscreenQr(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black54,
        barrierDismissible: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => GroupInviteQrFullscreen(
          code: _code,
          link: _link,
          onCopy: (value, message) => _copy(context, value, message),
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 16.0)
          : const EdgeInsets.fromLTRB(22.0, 22.0, 22.0, 20.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(28.0),
        border: Border.all(
          color: inviteClosed ? colors.edgeSoft : colors.edge,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InviteHeader(
            closed: inviteClosed,
            onExpand: inviteClosed ? null : () => _openFullscreenQr(context),
          ),
          SizedBox(height: compact ? 14.0 : QurafySpacing.space5),

          // Konten yang bisa "nonaktif": QR, kode, dan tautan diredupkan
          // bersama saat undangan ditutup.
          Opacity(
            opacity: inviteClosed ? 0.45 : 1.0,
            child: IgnorePointer(
              ignoring: inviteClosed,
              child: Column(
                children: [
                  _InviteQrPanel(
                    data: _qrData,
                    size: qrSize,
                    closed: inviteClosed,
                  ),
                  SizedBox(height: compact ? 16.0 : QurafySpacing.space6),

                  // Kode dalam pill salin — gestur utama.
                  _CopyPill(
                    value: _code,
                    onCopy: () => _copy(context, _code, 'Kode disalin.'),
                  ),
                  SizedBox(height: compact ? 12.0 : QurafySpacing.space4),

                  // Baris tautan undangan (dari server) — seluruh baris menyalin.
                  _InviteLinkRow(
                    link: _link,
                    onCopy: () => _copy(context, _link, 'Tautan disalin.'),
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

/// Header kartu: overline "UNDANGAN" + judul, dengan tombol perbesar di kanan
/// (tersembunyi saat undangan ditutup).
class _InviteHeader extends StatelessWidget {
  final bool closed;
  final VoidCallback? onExpand;

  const _InviteHeader({required this.closed, required this.onExpand});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'UNDANGAN',
                style: typography.caption.copyWith(
                  color: closed ? colors.faint : colors.accent,
                  fontSize: 11.0,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                closed ? 'Undangan ditutup' : 'Undang anggota',
                style: typography.heading.copyWith(
                  color: closed ? colors.faint : colors.ink,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              if (!closed) ...[
                const SizedBox(height: 3.0),
                Text(
                  'Minta mereka memindai QR ini.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (onExpand != null) ...[
          const SizedBox(width: 12.0),
          GestureDetector(
            onTap: onExpand,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 36.0,
              height: 36.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.maximize2,
                size: 16.0,
                color: colors.body,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Panel QR: petak putih dengan bingkai sudut (corner tick) gaya pemindai modern
/// dan bayangan lembut. Menampilkan label "ditutup" menimpa QR saat nonaktif.
class _InviteQrPanel extends StatelessWidget {
  final String data;
  final double size;
  final bool closed;

  const _InviteQrPanel({
    required this.data,
    required this.size,
    required this.closed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Petak QR putih selalu (QR harus kontras tinggi untuk bisa dipindai).
    final qrTile = Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: QrImageView(
        data: data,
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
    );

    return SizedBox(
      // Beri ruang untuk bingkai sudut di luar petak putih.
      width: size + 24.0,
      height: size + 24.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Corner ticks di keempat sudut — sinyal "ini area pindai".
          Positioned.fill(child: CustomPaint(painter: _CornerTicksPainter(colors.accent))),
          qrTile,
          if (closed)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 9.0,
              ),
              decoration: BoxDecoration(
                color: colors.ink,
                borderRadius: BorderRadius.circular(100.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.ban, size: 14.0, color: colors.surface),
                  const SizedBox(width: 6.0),
                  Text(
                    'Undangan ditutup',
                    style: typography.caption.copyWith(
                      color: colors.surface,
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Bingkai sudut (empat siku) mengelilingi area QR — motif "area pemindaian".
class _CornerTicksPainter extends CustomPainter {
  final Color color;

  const _CornerTicksPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    const len = 18.0;
    const inset = 1.0;
    final w = size.width;
    final h = size.height;

    // Kiri-atas.
    canvas.drawLine(Offset(inset, inset + len), Offset(inset, inset), paint);
    canvas.drawLine(Offset(inset, inset), Offset(inset + len, inset), paint);
    // Kanan-atas.
    canvas.drawLine(Offset(w - inset - len, inset), Offset(w - inset, inset), paint);
    canvas.drawLine(Offset(w - inset, inset), Offset(w - inset, inset + len), paint);
    // Kiri-bawah.
    canvas.drawLine(Offset(inset, h - inset - len), Offset(inset, h - inset), paint);
    canvas.drawLine(Offset(inset, h - inset), Offset(inset + len, h - inset), paint);
    // Kanan-bawah.
    canvas.drawLine(Offset(w - inset - len, h - inset), Offset(w - inset, h - inset), paint);
    canvas.drawLine(Offset(w - inset, h - inset - len), Offset(w - inset, h - inset), paint);
  }

  @override
  bool shouldRepaint(_CornerTicksPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pill kode undangan — monospace-ish lebar, tombol salin menyatu di kanan.
class _CopyPill extends StatelessWidget {
  final String value;
  final VoidCallback onCopy;

  const _CopyPill({required this.value, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onCopy,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 14.0, 12.0),
        decoration: BoxDecoration(
          color: colors.edgeSoft,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: colors.edge, width: 1.0),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style: typography.heading.copyWith(
                    color: colors.ink,
                    fontSize: 22.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4.0,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12.0),
            Container(
              width: 30.0,
              height: 30.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.copy,
                size: 14.0,
                color: colors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris tautan undangan dari server — ikon + teks terpotong, seluruh baris
/// menyalin tautan.
class _InviteLinkRow extends StatelessWidget {
  final String link;
  final VoidCallback onCopy;

  const _InviteLinkRow({required this.link, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onCopy,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 11.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.link, size: 15.0, color: colors.accent),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                link,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.body,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Icon(LucideIcons.copy, size: 14.0, color: colors.muted),
          ],
        ),
      ),
    );
  }
}

/// Halaman **QR ukuran penuh** — overlay transparan gelap dengan petak QR besar
/// di tengah, plus kode & tautan di bawahnya.
///
/// Dibuka dari ikon perbesar pada [GroupInviteHero]. Ditaruh di atas route
/// transparan ([PageRouteBuilder] `opaque: false`), jadi latar aslinya tetap
/// samar terlihat di baliknya. Ketuk area luar atau tombol tutup untuk kembali.
class GroupInviteQrFullscreen extends StatelessWidget {
  /// Kode undangan — sekaligus **isi QR** (kode mentah) dan teks di bawahnya.
  final String code;

  /// Tautan undangan dari server (`inviteLink`), ditampilkan & disalin apa
  /// adanya. Mobile tidak menyusun tautan.
  final String link;

  /// Salin ke clipboard + pesan. Diteruskan pemanggil agar logikanya satu.
  final Future<void> Function(String value, String message) onCopy;

  const GroupInviteQrFullscreen({
    super.key,
    required this.code,
    required this.link,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // QR sebesar yang muat di sisi terpendek layar, menyisakan ruang kode.
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final qrSize = (shortest * 0.7).clamp(220.0, 340.0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Tangkap ketukan di luar kartu untuk menutup.
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              behavior: HitTestBehavior.opaque,
              child: const SizedBox.expand(),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Petak QR putih besar.
                  Container(
                    width: qrSize,
                    height: qrSize,
                    padding: const EdgeInsets.all(18.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 40,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: QrImageView(
                      data: code,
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
                  const SizedBox(height: QurafySpacing.space5),

                  // Kode unik — tap untuk salin.
                  GestureDetector(
                    onTap: () => onCopy(code, 'Kode disalin.'),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18.0,
                        vertical: 10.0,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(100.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            code,
                            style: typography.heading.copyWith(
                              color: colors.ink,
                              fontSize: 20.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 3.0,
                            ),
                          ),
                          const SizedBox(width: 10.0),
                          Icon(
                            LucideIcons.copy,
                            size: 15.0,
                            color: colors.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),

                  // Tautan singkat — tap untuk salin.
                  GestureDetector(
                    onTap: () => onCopy(link, 'Tautan disalin.'),
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      link,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.copyWith(
                        color: colors.accent,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                        decorationColor: colors.accent.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Tombol tutup di kanan atas.
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12.0,
            right: 16.0,
            child: GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 40.0,
                height: 40.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.x,
                  size: 20.0,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu **kesiapan anggota** — tugas utama host sebelum menekan Start.
///
/// Menjawab satu pertanyaan: *siapa yang sudah konfirmasi (ACC) dan siapa yang
/// belum?* Anggota ditampilkan sebagai **deret lingkaran** (avatar bulat dengan
/// nama di bawah dan lencana status menempel di sudutnya) — centang hijau untuk
/// **Siap**, jam redup untuk **Menunggu**. Ringkasan di kepala kartu memberi
/// hitungan sekilas ("3 siap · 2 menunggu").
///
/// Urutannya menaruh yang **Siap** lebih dahulu, lalu yang **Menunggu** —
/// konsisten dengan kesan tenang: menunggu bukan alarm.
///
/// Status diambil dari [KhatamGroupMember.membershipStatus] (`active` = siap,
/// `pending` = menunggu) — sumber tunggal, tanpa field baru.
class _ReadinessCard extends StatelessWidget {
  final List<KhatamGroupMember> members;

  const _ReadinessCard({required this.members});

  /// Lebar satu entri lingkaran — cukup untuk nama panjang terpotong elipsis.
  static const double _tileWidth = 72.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Siap di atas, menunggu di bawah. Urutan di dalam tiap kelompok menjaga
    // urutan masukan (host sudah ada di depan lewat `hostsFirst`).
    final ready = members.where((m) => !m.isPending).toList();
    final pending = members.where((m) => m.isPending).toList();
    final ordered = [...ready, ...pending];

    // Tanpa kartu/section: cukup baris header lalu deret lingkaran, langsung
    // di atas kertas. Lebih ringan dan tak menambah blok dekoratif.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.users, size: 15.0, color: colors.muted),
            const SizedBox(width: 7.0),
            Expanded(
              child: Text(
                'Kesiapan anggota',
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
            ),
            _ReadySummary(
              readyCount: ready.length,
              pendingCount: pending.length,
            ),
          ],
        ),
        const SizedBox(height: QurafySpacing.space4),

        // Deret lingkaran anggota — turun baris bila tak muat, tanpa list.
        Wrap(
          spacing: QurafySpacing.space2,
          runSpacing: QurafySpacing.space4,
          children: [
            for (final member in ordered)
              SizedBox(
                width: _tileWidth,
                child: _ReadinessCircle(
                  member: member,
                  isReady: !member.isPending,
                  colors: colors,
                  typography: typography,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Satu anggota dalam deret kesiapan: **avatar bulat** dengan lencana status di
/// sudut kanan-bawah (centang hijau = siap, jam = menunggu), lalu **nama di
/// bawahnya** dan penanda kecil (mahkota untuk host, "kamu" untuk diri sendiri).
class _ReadinessCircle extends StatelessWidget {
  final KhatamGroupMember member;
  final bool isReady;
  final QurafyColors colors;
  final QurafyTypography typography;

  const _ReadinessCircle({
    required this.member,
    required this.isReady,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    const avatarSize = 54.0;
    const badgeSize = 19.0;

    // Warna aksen per status — dipakai konsisten untuk avatar, lencana, nama.
    final accent = isReady ? colors.accent : colors.faint;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            // Polos di atas kertas: isi avatar (edgeSoft) sudah kontras sendiri.
            GroupMemberAvatar(member: member, size: avatarSize),
            // Lencana status menempel di sudut kanan-bawah avatar.
            Positioned(
              right: 0.0,
              bottom: 0.0,
              child: Container(
                key: Key('readiness.badge.${member.id}'),
                width: badgeSize,
                height: badgeSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isReady ? colors.accent : colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.paper, width: 2.0),
                ),
                child: Icon(
                  isReady ? LucideIcons.check : LucideIcons.clock,
                  size: 10.5,
                  color: isReady ? colors.onAccent : colors.faint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7.0),
        Text(
          member.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: typography.body.copyWith(
            color: isReady ? colors.ink : colors.muted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
        const SizedBox(height: 1.0),
        // Baris mikro: "kamu" untuk diri sendiri, mahkota untuk host. Bila
        // keduanya, tampil berdampingan rapi.
        Text(
          [if (member.isHost) 'Host', if (member.isMe) 'kamu'].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: typography.caption.copyWith(
            color: accent.withValues(alpha: 0.75),
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }
}

/// Ringkasan kesiapan bergaya chip: titik hijau + "N siap", dan bila ada,
/// "· N menunggu" redup. Ringkas, tanpa ikon besar agar tak bersaing dengan
/// deret avatar di bawahnya.
class _ReadySummary extends StatelessWidget {
  final int readyCount;
  final int pendingCount;

  const _ReadySummary({required this.readyCount, required this.pendingCount});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7.0,
          height: 7.0,
          decoration: BoxDecoration(
            color: colors.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6.0),
        Text(
          '$readyCount siap',
          style: typography.caption.copyWith(
            color: colors.accent,
            fontSize: 12.0,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
        if (pendingCount > 0) ...[
          Text(
            '  ·  ',
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 12.0,
            ),
          ),
          Text(
            '$pendingCount menunggu',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ],
    );
  }
}

/// Kartu jadwal untuk grup **terkunci** — menggantikan tombol Start biasa.
///
/// Grup yang dibuat dengan `startDate` di masa depan mulai **otomatis** saat
/// tanggalnya tiba (§3.20.5). Namun host tetap diberi jalan keluar: satu tombol
/// tenang **"Mulai sekarang juga"** yang memanggil start paksa. Bila server
/// belum mengizinkan (masih menjawab `409 GROUP_START_LOCKED`), pesannya
/// ditampilkan di kartu ini supaya host tahu grup memang terkunci jadwal.
///
/// Bentuknya menenangkan: satu ikon kalender, judul "Mulai otomatis", tanggal
/// mulai tebal, satu baris keterangan, lalu tombol outline di bawahnya.
class _ScheduledStartCard extends StatelessWidget {
  /// Hari grup dijadwalkan mulai (TZ host).
  final DateTime startDate;

  /// Dipanggil saat host menekan "Mulai sekarang juga".
  final VoidCallback onStart;

  /// Start paksa sedang berjalan — tombol dinonaktifkan.
  final bool isStarting;

  /// Pesan galat dari server (mis. `409 GROUP_START_LOCKED`), atau `null`.
  final String? errorMessage;

  const _ScheduledStartCard({
    required this.startDate,
    required this.onStart,
    this.isStarting = false,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 16.0),
          decoration: BoxDecoration(
            color: colors.edgeSoft,
            borderRadius: BorderRadius.circular(18.0),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40.0,
                height: 40.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.calendarClock,
                  size: 19.0,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mulai otomatis',
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      _formatDate(startDate),
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 5.0),
                    Text(
                      'Grup berjalan sendiri pada tanggal ini — kamu tidak perlu '
                      'menekan apa pun.',
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.0,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        // Jalan keluar: start paksa lebih awal. Bila server belum mengizinkan,
        // [errorMessage] menjelaskan kenapa (grup terkunci jadwal).
        SizedBox(
          width: double.infinity,
          child: QfButton(
            onPressed: isStarting ? null : onStart,
            variant: QfButtonVariant.secondary,
            size: QfButtonSize.lg,
            icon: LucideIcons.play,
            label: isStarting ? 'Memulai…' : 'Mulai sekarang juga',
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: QurafySpacing.space3),
          _ScheduledLockedNotice(message: errorMessage!, startDate: startDate),
        ],
      ],
    );
  }
}

/// Catatan saat start paksa ditolak karena grup masih terkunci jadwal
/// (`409 GROUP_START_LOCKED`) — kotak redup dengan ikon kalender, bukan nada
/// alarm. Menjelaskan bahwa grup memang menunggu tanggalnya.
class _ScheduledLockedNotice extends StatelessWidget {
  final String message;
  final DateTime startDate;

  const _ScheduledLockedNotice({
    required this.message,
    required this.startDate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12.0, 11.0, 14.0, 11.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30.0,
            height: 30.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.calendarClock,
              size: 15.0,
              color: colors.muted,
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Masih menunggu jadwal',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  '$message Grup akan mulai sendiri pada '
                  '${_formatDate(startDate)}.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Blok Start host: satu tombol besar (gelap, bukan hijau) + catatan tenang.
///
/// **Syarat minimum**: minimal satu anggota **lain** (selain host) sudah
/// mengonfirmasi ACC. Selama [otherReadyCount] masih 0, tombol **dinonaktifkan**
/// dan catatan menjelaskan kenapa.
///
/// Catatan menyesuaikan keadaan:
/// - belum ada anggota lain yang ACC → ajakan mengundang/menunggu;
/// - [pendingCount] > 0 → pengingat tenang sebelum host menekan tombol;
/// - **[errorMessage]** terisi → server menolak start (§3.20.5).
class _StartBlock extends StatelessWidget {
  final VoidCallback onStart;
  final int pendingCount;

  /// Jumlah anggota selain host yang sudah ACC — penentu tombol aktif.
  final int otherReadyCount;

  /// Pesan galat start dari server (mis. start ditolak karena pending).
  final String? errorMessage;

  /// Start sedang berjalan — tombol dinonaktifkan & berdenyut "Memulai…".
  final bool isStarting;

  const _StartBlock({
    required this.onStart,
    this.pendingCount = 0,
    this.otherReadyCount = 0,
    this.errorMessage,
    this.isStarting = false,
  });

  @override
  Widget build(BuildContext context) {
    final canStart = otherReadyCount > 0;

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: QfButton(
            onPressed: (isStarting || !canStart) ? null : onStart,
            variant: QfButtonVariant.dark,
            size: QfButtonSize.lg,
            icon: LucideIcons.play,
            label: isStarting ? 'Memulai…' : 'Mulai grup sekarang',
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        // Satu komponen catatan lembut untuk semua keadaan — konsisten.
        _StartNotice(
          message: errorMessage,
          pendingCount: pendingCount,
          canStart: canStart,
        ),
      ],
    );
  }
}

/// Catatan lembut di bawah tombol Start: kotak redup dengan ikon **jam dalam
/// bulatan** di kiri, lalu judul tebal + keterangan redup.
///
/// Empat keadaan, satu wujud:
/// - **[canStart] `false`** → belum ada anggota lain yang ACC; tombol terkunci,
///   catatan menjelaskan syaratnya.
/// - **[message]** terisi → server menolak start karena pending (§3.20.5);
///   [message] jadi baris keterangan.
/// - **[pendingCount] > 0** → pengingat tenang sebelum host menekan tombol.
/// - semuanya normal → catatan netral ("Giliran dibagi otomatis…").
///
/// Nada tenang, bukan alarm: menunggu bukan kesalahan pengguna.
class _StartNotice extends StatelessWidget {
  /// Pesan galat dari server, atau `null`.
  final String? message;

  /// Jumlah anggota yang belum ACC.
  final int pendingCount;

  /// Apakah syarat minimum (1 anggota lain ACC) sudah terpenuhi.
  final bool canStart;

  const _StartNotice({
    this.message,
    this.pendingCount = 0,
    this.canStart = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final hasPending = pendingCount > 0;
    final hasError = message != null;
    final locked = !canStart;
    final emphasized = locked || hasPending || hasError;
    final tone = emphasized ? colors.muted : colors.faint;

    final String title;
    final String body;
    if (locked) {
      title = 'Butuh 1 anggota lagi';
      body =
          'Minimal satu anggota selain kamu harus konfirmasi dulu sebelum '
          'grup bisa dimulai.';
    } else if (hasError) {
      title = hasPending
          ? '$pendingCount anggota belum konfirmasi'
          : 'Masih ada anggota belum konfirmasi';
      body =
          '$message Lihat anggota bertanda jam di atas — mereka belum '
          'menerima undangan.';
    } else if (hasPending) {
      title = '$pendingCount anggota belum konfirmasi';
      body = 'Kamu bisa memulai nya sekarang, dengan itu mereka otomatis tidak ikut serta.';
    } else {
      title = 'Giliran dibagi otomatis';
      body = 'Giliran dibagi otomatis begitu grup dimulai.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12.0, 11.0, 14.0, 11.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Ikon jam dalam bulatan — jangkar visual yang tenang.
          Container(
            width: 30.0,
            height: 30.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(LucideIcons.clock, size: 15.0, color: colors.muted),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typography.body.copyWith(
                    color: emphasized ? colors.ink : colors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  body,
                  style: typography.caption.copyWith(
                    color: tone,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
            group.startsInFuture
                ? 'Grup mulai ${_formatDate(group.startDate!)}'
                : 'Menunggu host memulai grup',
            textAlign: TextAlign.center,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            group.startsInFuture
                ? 'Berjalan otomatis pada tanggal itu.'
                : 'Halaman grup terbuka sendiri begitu dimulai.',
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

/// Popup saat Start ditolak karena masih ada anggota pending (§3.20.5).
///
/// Menampilkan **siapa saja** yang belum ACC sebagai **deret lingkaran** —
/// bahasa visual yang sama dengan kartu kesiapan di lobby (avatar + nama +
/// lencana jam), bukan daftar baris. Lalu catatan tenang bahwa mereka **tidak
/// akan ikut serta** bila host memulai sekarang, dan dua pilihan:
/// - **Mulai sekarang** → `force:true`; server menghapus anggota pending
///   permanen & grup berjalan tanpa mereka.
/// - **Batal** → kembali ke lobby, host bisa menunggu lebih dulu.
class _PendingMembersDialog extends StatelessWidget {
  final List<KhatamGroupMember> pending;

  const _PendingMembersDialog({required this.pending});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 24.0,
        vertical: 24.0,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26.0)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22.0, 20.0, 14.0, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Belum konfirmasi',
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 17.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  // Chip jumlah — ringkas dan tenang.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10.0,
                      vertical: 5.0,
                    ),
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(100.0),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.clock,
                          size: 12.0,
                          color: colors.muted,
                        ),
                        const SizedBox(width: 5.0),
                        Text(
                          '${pending.length}',
                          style: typography.caption.copyWith(
                            color: colors.muted,
                            fontSize: 12.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6.0),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(false),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 32.0,
                      height: 32.0,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.x,
                        size: 16.0,
                        color: colors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              child: Text(
                'Mereka belum menerima undangan. Kalau kamu mulai sekarang, '
                'mereka tidak ikut serta.',
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 13.0,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),

            // Deret lingkaran anggota pending — bisa menggulir bila banyak.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22.0),
                child: Wrap(
                  spacing: QurafySpacing.space2,
                  runSpacing: QurafySpacing.space4,
                  children: [
                    for (final member in pending)
                      SizedBox(
                        width: 72.0,
                        child: _ReadinessCircle(
                          member: member,
                          isReady: false,
                          colors: colors,
                          typography: typography,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),

            Padding(
              padding: const EdgeInsets.fromLTRB(22.0, 0, 22.0, 20.0),
              child: Row(
                children: [
                  // Batal di kiri (outline netral).
                  Expanded(
                    child: QfButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      variant: QfButtonVariant.secondary,
                      size: QfButtonSize.lg,
                      label: 'Batal',
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  // Aksi utama di kanan — gelap, penekanan jelas.
                  Expanded(
                    child: QfButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.lg,
                      label: 'Mulai sekarang',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
