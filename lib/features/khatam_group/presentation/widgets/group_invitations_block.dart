import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../l10n/khatam_group_labels.dart';
import '../../../../core/widgets/qf_snack_bar.dart';

import '../../domain/entities/group_invitation.dart';
import '../bloc/invitations/group_invitations_bloc.dart';

/// Blok undangan pending di layar pembuka tab "Bareng" (§3.20.19).
///
/// Hanya ditampilkan saat pengguna **belum punya grup aktif** — penerima
/// undangan tidak bisa membuka Detail sebelum menerima, dan bila sudah punya
/// grup aktif, Terima justru ditolak `409 ALREADY_IN_ACTIVE_GROUP`. Saat daftar
/// kosong atau masih memuat, blok ini menghilang tanpa mengambil ruang.
class GroupInvitationsBlock extends StatelessWidget {
  /// Dipanggil setelah Terima berhasil, dengan grup yang baru diterima.
  final void Function(BuildContext context) onAccepted;

  const GroupInvitationsBlock({super.key, required this.onAccepted});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GroupInvitationsBloc, GroupInvitationsState>(
      listenWhen: (prev, next) =>
          next.message != null ||
          next.errorMessage != null ||
          // Hanya saat transisi terima — `acceptedGroup` menetap di state.
          (next.acceptedGroup != null && prev.acceptedGroup == null),
      listener: (context, state) {
        if (state.message != null) {
          QfSnackBar.success(
            context,
            localizedKhatamGroupMessage(context.l10n, state.message!),
          );
          context.read<GroupInvitationsBloc>().add(
            const ClearInvitationsMessage(),
          );
        } else if (state.errorMessage != null) {
          QfSnackBar.error(
            context,
            localizedKhatamGroupMessage(context.l10n, state.errorMessage!),
          );
        }
        if (state.acceptedGroup != null) {
          onAccepted(context);
        }
      },
      builder: (context, state) {
        final invitations = state.invitations;
        if (invitations.isEmpty) return const SizedBox.shrink();

        final colors = context.colors;
        final typography = context.typography;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              invitations.length > 1
                  ? context.l10n.khatamGroupInvitationsForYou(
                      invitations.length,
                    )
                  : context.l10n.khatamGroupInvitationsForYouShort,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 10.0),
            for (var i = 0; i < invitations.length; i++) ...[
              // Kartu pertama saja yang bergetar saat muncul — menarik mata ke
              // undangan tanpa membuat seluruh daftar bergetar bersamaan.
              _ShakeOnAppear(
                enabled: i == 0,
                child: _InvitationCard(
                  invitation: invitations[i],
                  busy: state.isActionInProgress,
                ),
              ),
              if (i < invitations.length - 1) const SizedBox(height: 8.0),
            ],
          ],
        );
      },
    );
  }
}

/// Kartu satu undangan pending — **informatif, ringkas & eye-catching**.
///
/// Kepala kartu bergradasi **netral** (abu lembut → permukaan), avatar host
/// **bulat bergradasi gelap** (senada permukaan plan), lalu chip data (mode &
/// target), dan baris aksi: label **Terima undangan** di kiri dengan dua tombol
/// **bulat berikon** di kanan — Terima aksen hijau (dengan pendar lembut),
/// Tolak netral.
class _InvitationCard extends StatelessWidget {
  final GroupInvitation invitation;

  /// Aksi sedang berjalan — kunci tombol agar tidak dobel kirim.
  final bool busy;

  const _InvitationCard({required this.invitation, required this.busy});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: colors.edge, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kepala bergradasi netral — memberi dimensi tanpa memakai aksen.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 10.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.edgeSoft, colors.surface],
              ),
              border: Border(
                bottom: BorderSide(color: colors.edge, width: 1.0),
              ),
            ),
            child: _Identity(invitation: invitation),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12.0, 10.0, 12.0, 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ChipRow(invitation: invitation),
                const SizedBox(height: 10.0),
                _Actions(invitation: invitation, busy: busy),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Identitas: avatar host **netral gelap** + "Mengundangmu ke …" + nama host.
class _Identity extends StatelessWidget {
  final GroupInvitation invitation;

  const _Identity({required this.invitation});

  /// Inisial nama host (1 huruf) untuk avatar pengganti.
  String get _initial {
    final name = invitation.hostName.trim();
    return name.isEmpty ? '?' : name.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        // Avatar bulat bergradasi — senada dengan permukaan gelap kartu lain
        // di layar (planSurface), sehingga terasa satu bahasa visual.
        Container(
          width: 36.0,
          height: 36.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
            ),
          ),
          child: Text(
            _initial,
            style: typography.heading.copyWith(
              color: Colors.white,
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                invitation.hostName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                context.l10n.khatamGroupInvitedYouTo(invitation.groupName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.0,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Chip data ringkas: mode & target undangan.
class _ChipRow extends StatelessWidget {
  final GroupInvitation invitation;

  const _ChipRow({required this.invitation});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: [
        _InfoChip(
          icon: LucideIcons.repeat2,
          label: invitation.mode.localizedLabel(context.l10n),
        ),
        _InfoChip(
          icon: LucideIcons.calendarDays,
          label: context.l10n.khatamGroupTargetLabel(
            khatamGroupShortDate(context.l10n, invitation.targetDate),
          ),
        ),
      ],
    );
  }
}

/// Chip kecil berikon untuk satu butir data undangan.
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(100.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: colors.muted),
          const SizedBox(width: 5.0),
          Text(
            label,
            style: typography.caption.copyWith(
              color: colors.body,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris aksi: label **Terima undangan** + tombol bulat Tolak & Terima.
class _Actions extends StatelessWidget {
  final GroupInvitation invitation;
  final bool busy;

  const _Actions({required this.invitation, required this.busy});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Expanded(
          child: Text(
            context.l10n.khatamGroupAcceptInvitation,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: colors.ink,
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        _CircleAction(
          icon: LucideIcons.x,
          tooltip: context.l10n.khatamGroupDecline,
          onTap: busy
              ? null
              : () => context.read<GroupInvitationsBloc>().add(
                  RejectInvitation(invitation.groupId),
                ),
        ),
        const SizedBox(width: 8.0),
        _CircleAction(
          icon: LucideIcons.check,
          tooltip: context.l10n.khatamGroupAccept,
          filled: true,
          onTap: busy
              ? null
              : () => context.read<GroupInvitationsBloc>().add(
                  AcceptInvitation(invitation.groupId),
                ),
        ),
      ],
    );
  }
}

/// Tombol bulat berikon. [filled] `true` = lingkaran aksen penuh dengan pendar
/// lembut (Terima); sebaliknya lingkaran ber-border netral (Tolak).
/// `onTap == null` = nonaktif (redup).
class _CircleAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool filled;
  final VoidCallback? onTap;

  const _CircleAction({
    required this.icon,
    required this.tooltip,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null;

    final Color background = filled
        ? (enabled ? colors.accent : colors.edgeSoft)
        : (enabled ? colors.surface : colors.edgeSoft);
    final Color foreground = filled
        ? (enabled ? colors.onAccent : colors.faint)
        : (enabled ? colors.body : colors.faint);

    // Pendar aksen halus pada tombol Terima → ajakan yang hidup.
    final List<BoxShadow> shadow = filled && enabled
        ? [
            BoxShadow(
              color: colors.accent.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
        : const [];

    return Tooltip(
      message: tooltip,
      child: Container(
        width: 38.0,
        height: 38.0,
        decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: shadow),
        child: Material(
          color: background,
          shape: CircleBorder(
            side: filled
                ? BorderSide.none
                : BorderSide(
                    color: enabled ? colors.edge : colors.edgeSoft,
                    width: 1.0,
                  ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Icon(icon, size: 17.0, color: foreground),
          ),
        ),
      ),
    );
  }
}

/// Membuat anak-nya **bergetar sekali** saat pertama kali muncul, disertai
/// getaran haptic — penanda halus bahwa ada undangan yang menunggu keputusan.
///
/// Getaran memakai [TweenSequence] yang mereda (amplitudo mengecil) selama
/// ±600 ms, lalu berhenti. Hanya dipicu **sekali** per pemasangan widget
/// ([initState]); bila [enabled] `false` atau pengguna mematikan animasi
/// (`MediaQuery.disableAnimationsOf`), tidak ada getaran maupun haptic.
class _ShakeOnAppear extends StatefulWidget {
  final Widget child;

  /// Bila `false`, anak ditampilkan apa adanya tanpa animasi.
  final bool enabled;

  const _ShakeOnAppear({required this.child, required this.enabled});

  @override
  State<_ShakeOnAppear> createState() => _ShakeOnAppearState();
}

class _ShakeOnAppearState extends State<_ShakeOnAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  /// Pergeseran horizontal (px) yang mereda: 0 → kiri-kanan mengecil → 0.
  late final Animation<double> _shift = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -6.0), weight: 1),
    TweenSequenceItem(tween: Tween(begin: -6.0, end: 6.0), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 6.0, end: -4.0), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -4.0, end: 4.0), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 4.0, end: -2.0), weight: 1.5),
    TweenSequenceItem(tween: Tween(begin: -2.0, end: 0.0), weight: 1.5),
  ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    // Setelah frame pertama: hormati reduced-motion, lalu picu getaran.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      HapticFeedback.mediumImpact();
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return AnimatedBuilder(
      animation: _shift,
      builder: (context, child) =>
          Transform.translate(offset: Offset(_shift.value, 0), child: child),
      child: widget.child,
    );
  }
}
