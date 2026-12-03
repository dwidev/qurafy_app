import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:qurafy_app/core/constants/app_env.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';

import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../bloc/group_detail/group_detail_bloc.dart';
import '../bloc/manage_invite/manage_invite_bloc.dart';
import '../l10n/khatam_group_labels.dart';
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

  /// **Notifikasi** bahwa host membatalkan grup (hapus permanen) dari lobby —
  /// penghapusan sendiri dilakukan view lewat `GroupDetailBloc`, callback ini
  /// memberitahu penampung supaya bereaksi (keluar dari ruang tunggu).
  final VoidCallback? onGroupRemoved;

  /// Tombol opsional di kiri judul — mis. "kembali" pada rute tautan langsung.
  final Widget? headerLeading;

  const GroupLobbyView({
    super.key,
    required this.groupId,
    this.onGroupRemoved,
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

    final l10n = context.l10n;
    final confirmed = await QfNativeConfirmDialog.show(
      context: context,
      title: l10n.khatamGroupCancelGroupTitle,
      message: l10n.khatamGroupCancelGroupBody(group.name),
      confirmLabel: l10n.khatamGroupCancelGroup,
      cancelLabel: l10n.commonCancel,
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
          if (widget.onGroupRemoved != null) widget.onGroupRemoved!();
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
              ? localizedKhatamGroupError(
                  context.l10n,
                  state.errorCode,
                  state.error,
                )
              : null,
          startLockedError: state.errorCode == 'GROUP_START_LOCKED'
              ? localizedKhatamGroupError(
                  context.l10n,
                  state.errorCode,
                  state.error,
                )
              : null,
          isStarting: state.isActionInProgress,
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
                        compact: true,
                        code: invite?.code,
                        link: invite?.inviteLink,
                        inviteClosed: inviteState.isClosed,
                        inviteActive: inviteState.isInviteActive,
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
                context.l10n.khatamGroupWaitingRoom,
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
                      context.l10n.khatamGroupModeTarget(
                        group.mode.localizedLabel(context.l10n),
                        khatamGroupShortDate(context.l10n, group.targetDate),
                      ),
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
            label: context.l10n.khatamGroupReload,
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
  final bool isBusy;
  final VoidCallback onTap;

  const _CancelGroupButton({required this.isBusy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final danger = context.colors.danger;
    return Center(
      child: TextButton.icon(
        onPressed: isBusy ? null : onTap,
        icon: Icon(LucideIcons.trash2, size: 16.0, color: danger),
        label: Text(
          context.l10n.khatamGroupCancelGroup,
          style: context.typography.body.copyWith(
            color: danger,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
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
  /// Layar pendek: rapatkan padding & sembunyikan subjudul agar muat.
  final bool compact;

  /// Undangan sudah ditutup: QR/kode/tautan tetap tampil tapi diredupkan dan
  /// diberi label supaya jelas tak lagi berfungsi. Dipakai layar Kelola
  /// undangan setelah host menekan "Stop undangan".
  final bool inviteClosed;

  /// Undangan benar-benar bisa dipakai join — otoritas dari server `isActive`
  /// (§3.20.7), bukan hitungan klien. `false` → kartu diredupkan, aksi
  /// salin/Q R diperlumpuhkan, dan label menjelaskan sebabnya ([inviteClosed]
  /// "ditutup" vs selebihnya "kedaluwarsa").
  ///
  /// Bawaannya `true` supaya pemanggil lama (mis. tes/pratinjau) tak berubah.
  final bool inviteActive;

  /// Kode undangan dari server (`GRP-XXXX-XXXX`). `null` selama belum termuat —
  /// placeholder ditampilkan alih-alih kode karangan.
  final String? code;

  /// Tautan undangan dari server. `null` selama belum termuat.
  final String? link;

  const GroupInviteHero({
    super.key,
    this.compact = false,
    this.inviteClosed = false,
    this.inviteActive = true,
    this.code,
    this.link,
  });

  /// Kartu tampil "mati": undangan tidak bisa dipakai (ditutup, kedaluwarsa,
  /// atau grup tak lagi menerima anggota). Gerbang tunggal untuk peredupan &
  /// pelumpuhan aksi.
  bool get _isInactive => !inviteActive;

  /// Label singkat alasan undangan mati — "ditutup" bila host menutupnya,
  /// selebihnya "kedaluwarsa".
  String _inactiveLabel(AppLocalizations l10n) => inviteClosed
      ? l10n.khatamGroupInviteClosed
      : l10n.khatamGroupInviteExpired;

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
      return '${AppEnv.shortWebBaseUrl}/g/${raw.substring(4)}';
    }
    return '${AppEnv.shortWebBaseUrl}/g/••••••';
  }

  /// Tautan penuh (versi panjang) yang disalin ke clipboard.
  String get _link {
    if (link != null && link!.isNotEmpty) return link!;
    final raw = code;
    if (raw != null && raw.isNotEmpty) return '${AppEnv.webBaseUrl}/join/$raw';
    return '${AppEnv.webBaseUrl}/join/';
  }

  /// Ukuran petak QR. Menyusut satu langkah di layar pendek agar tetap muat
  /// tanpa gulir, tapi tidak pernah lebih kecil dari yang masih terbaca.
  double get qrSize => compact ? 156.0 : 196.0;

  Future<void> _copy(BuildContext context, String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    QfSnackBar.success(context, message);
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
          data: _shortLink,
          code: _code,
          link: _shortLink,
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
          color: _isInactive ? colors.edgeSoft : colors.edge,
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
          // Judul + tombol perbesar di kanan (hanya saat undangan aktif).
          Row(
            children: [
              // Spacer kiri selebar tombol agar judul tetap benar-benar tengah.
              const SizedBox(width: 32.0),
              Expanded(
                child: Text(
                  context.l10n.khatamGroupInviteMembers,
                  textAlign: TextAlign.center,
                  style: typography.heading.copyWith(
                    color: _isInactive ? colors.faint : colors.ink,
                    fontSize: 16.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (!_isInactive)
                GestureDetector(
                  onTap: () => _openFullscreenQr(context),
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
                      LucideIcons.maximize2,
                      size: 15.0,
                      color: colors.body,
                    ),
                  ),
                )
              else
                const SizedBox(width: 32.0),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 5.0),
            Text(
              _isInactive
                  ? (inviteClosed
                        ? context.l10n.khatamGroupInviteClosedNote
                        : context.l10n.khatamGroupInviteExpiredNote)
                  : context.l10n.khatamGroupAskScanQr,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: _isInactive ? colors.faint : colors.muted,
                fontSize: 12.5,
              ),
            ),
          ],
          SizedBox(height: compact ? 10.0 : QurafySpacing.space4),

          // Konten yang bisa "nonaktif": QR, kode, dan tautan diredupkan
          // bersama saat undangan ditutup.
          Opacity(
            opacity: _isInactive ? 0.4 : 1.0,
            child: IgnorePointer(
              ignoring: _isInactive,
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
                      if (_isInactive)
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
                                _inactiveLabel(context.l10n),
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
                    onTap: () => _copy(
                      context,
                      _code,
                      context.l10n.khatamGroupCodeCopied,
                    ),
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
                    onTap: () => _copy(
                      context,
                      _link,
                      context.l10n.khatamGroupLinkCopied,
                    ),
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

/// Halaman **QR ukuran penuh** — overlay transparan gelap dengan petak QR besar
/// di tengah, plus kode & tautan di bawahnya.
///
/// Dibuka dari ikon perbesar pada [GroupInviteHero]. Ditaruh di atas route
/// transparan ([PageRouteBuilder] `opaque: false`), jadi latar aslinya tetap
/// samar terlihat di baliknya. Ketuk area luar atau tombol tutup untuk kembali.
class GroupInviteQrFullscreen extends StatelessWidget {
  /// Isi QR (tautan singkat).
  final String data;

  /// Kode undangan yang ditampilkan di bawah QR.
  final String code;

  /// Tautan singkat yang ditampilkan & disalin.
  final String link;

  /// Salin ke clipboard + pesan. Diteruskan pemanggil agar logikanya satu.
  final Future<void> Function(String value, String message) onCopy;

  const GroupInviteQrFullscreen({
    super.key,
    required this.data,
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
                  ),
                  const SizedBox(height: QurafySpacing.space5),

                  // Kode unik — tap untuk salin.
                  GestureDetector(
                    onTap: () =>
                        onCopy(code, context.l10n.khatamGroupCodeCopied),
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
                    onTap: () =>
                        onCopy(link, context.l10n.khatamGroupLinkCopied),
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
                context.l10n.khatamGroupMemberReadiness,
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
            GroupMemberAvatar(
              member: member,
              size: avatarSize,
              photo: member.image,
            ),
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
          [
            if (member.isHost) context.l10n.khatamGroupHost,
            if (member.isMe) context.l10n.khatamGroupYou,
          ].join(' · '),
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
          context.l10n.khatamGroupReadyCount(readyCount),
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
            context.l10n.khatamGroupWaitingCount(pendingCount),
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
                      context.l10n.khatamGroupAutoStart,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      formatShortDate(startDate),
                      style: typography.heading.copyWith(
                        color: colors.ink,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 5.0),
                    Text(
                      context.l10n.khatamGroupAutoStartBody,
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
        QfButton(
          onPressed: isStarting ? null : onStart,
          variant: QfButtonVariant.secondary,
          size: QfButtonSize.lg,
          icon: LucideIcons.play,
          label: isStarting
              ? context.l10n.khatamGroupStarting
              : context.l10n.khatamGroupStartNow,
          expand: true,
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
                  context.l10n.khatamGroupWaitingSchedule,
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  '$message '
                  '${context.l10n.khatamGroupAutoStartOn(khatamGroupShortDate(context.l10n, startDate))}',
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
        QfButton(
          onPressed: (isStarting || !canStart) ? null : onStart,
          variant: QfButtonVariant.dark,
          size: QfButtonSize.lg,
          icon: LucideIcons.play,
          label: isStarting
              ? context.l10n.khatamGroupStarting
              : context.l10n.khatamGroupStartGroup,
          expand: true,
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

    final l10n = context.l10n;
    final hasPending = pendingCount > 0;
    final hasError = message != null;
    final locked = !canStart;
    final emphasized = locked || hasPending || hasError;
    final tone = emphasized ? colors.muted : colors.faint;

    final String title;
    final String body;
    if (locked) {
      title = l10n.khatamGroupNeedOneMember;
      body = l10n.khatamGroupNeedOneMemberBody;
    } else if (hasError) {
      title = hasPending
          ? l10n.khatamGroupUnconfirmedCount(pendingCount)
          : l10n.khatamGroupUnconfirmedTitle;
      body = '$message ${l10n.khatamGroupUnconfirmedBody}';
    } else if (hasPending) {
      title = l10n.khatamGroupUnconfirmedCount(pendingCount);
      body = l10n.khatamGroupStartWithoutPending;
    } else {
      title = l10n.khatamGroupTurnsAuto;
      body = l10n.khatamGroupTurnsAutoBody;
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
    final l10n = context.l10n;
    final target = l10n.khatamGroupFull30Juz;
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
            context.l10n.khatamGroupPeopleHere(members.length),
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
              modeLabel: group.mode.localizedLabel(context.l10n),
              target: target,
              days: days,
              targetDate: group.targetDate,
            )
          else ...[
            _InfoRow(
              icon: modeIcon,
              label: group.mode.localizedLabel(context.l10n),
              value: group.mode.localizedDescription(context.l10n),
            ),
            const SizedBox(height: 11.0),
            _InfoRow(
              icon: LucideIcons.bookOpenText,
              label: context.l10n.khatamGroupReadingTarget,
              value: target,
            ),
            const SizedBox(height: 11.0),
            _InfoRow(
              icon: LucideIcons.calendarDays,
              label: context.l10n.khatamGroupDeadline,
              value: _deadline(context.l10n, group.targetDate, days),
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
                ? context.l10n.khatamGroupGroupStartedOn(
                    khatamGroupShortDate(context.l10n, group.startDate!),
                  )
                : context.l10n.khatamGroupWaitingHost,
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
                ? context.l10n.khatamGroupRunsAutomatically
                : context.l10n.khatamGroupPageOpens,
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
                _deadline(context.l10n, targetDate, days),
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
              GroupMemberAvatar(
                member: member,
                size: size,
                photo: member.image,
              ),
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

/// "4 Nov 2026 · 21 hari lagi", atau "Hari ini" bila tinggal nol.
String _deadline(AppLocalizations l10n, DateTime targetDate, int days) =>
    days == 0
    ? l10n.coreTodayLabel
    : l10n.khatamGroupRemainingDaysMeta(
        khatamGroupShortDate(l10n, targetDate),
        days,
      );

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
                      context.l10n.khatamGroupNotConfirmed,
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
                context.l10n.khatamGroupPendingStartNote,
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
                      label: context.l10n.commonCancel,
                    ),
                  ),
                  const SizedBox(width: QurafySpacing.space3),
                  // Aksi utama di kanan — gelap, penekanan jelas.
                  Expanded(
                    child: QfButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.lg,
                      label: context.l10n.khatamGroupStartNow,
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
