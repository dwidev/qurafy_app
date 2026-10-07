import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/feature_keys.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/qf_pro_feature_wrapper.dart';

import '../../domain/entities/khatam_group.dart';
import '../bloc/history/group_history_bloc.dart';
import '../bloc/invitations/group_invitations_bloc.dart';
import '../bloc/my_group/my_group_bloc.dart';
import '../widgets/group_history_card.dart';
import '../widgets/group_invitations_block.dart';
import '../widgets/group_mode_info_sheet.dart';
import '../widgets/group_stage_view.dart';
import '../widgets/join_by_code_dialog.dart';
import 'create_group_page.dart';
import 'scan_qr_page.dart';

/// Isi tab "Bareng".
///
/// Karena satu orang hanya mengikuti satu grup, tab ini bukan daftar: ia
/// langsung menampilkan grup pengguna, atau, bila belum punya, satu layar
/// pembuka yang menuntun ke "Buat grup" atau "Gabung dengan kode".
class KhatamGroupHomePage extends StatelessWidget {
  const KhatamGroupHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => GetIt.I<MyGroupBloc>()..add(const LoadMyGroup()),
        ),
        BlocProvider(
          create: (_) =>
              GetIt.I<GroupInvitationsBloc>()..add(const LoadInvitations()),
        ),
      ],
      child: const _KhatamGroupHomeView(),
    );
  }
}

class _KhatamGroupHomeView extends StatelessWidget {
  const _KhatamGroupHomeView();

  /// Setelah grup dibuat/diikuti, muat ulang agar state selaras server.
  void _reload(BuildContext context) =>
      context.read<MyGroupBloc>().add(const RefreshMyGroup());

  Future<void> _createGroup(BuildContext context) async {
    final group = await CreateGroupPage.show(context);
    if (group == null || !context.mounted) return;
    _reload(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Grup "${group.name}" dibuat.')));
  }

  Future<void> _joinByCode(BuildContext context) async {
    final group = await JoinByCodeDialog.show(context);
    if (group == null || !context.mounted) return;
    _reload(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kamu bergabung ke "${group.name}".')),
    );
  }

  /// Pindai QR → langsung konfirmasi grup tanpa lewat dialog kode, karena QR
  /// sudah membawa undangannya sendiri. Bila kamera tak tersedia, pengguna bisa
  /// beralih ke dialog kode manual (yang dibuka pemanggil, bukan layar QR).
  Future<void> _scanQr(BuildContext context) async {
    final outcome = await ScanQrPage.show(context);
    if (!context.mounted) return;
    switch (outcome) {
      case ScanQrJoined(:final group):
        _reload(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kamu bergabung ke "${group.name}".')),
        );
      case ScanQrManualRequested():
        await _joinByCode(context);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MyGroupBloc, MyGroupState>(
      builder: (context, state) {
        final group = switch (state) {
          MyGroupLoaded(:final group) => group,
          MyGroupFailure(:final group) => group,
          _ => null,
        };

        if (state is MyGroupLoading) {
          return const _HomeLoading();
        }
        if (state is MyGroupFailure && group == null) {
          return _HomeError(
            message: state.message,
            onRetry: () => context.read<MyGroupBloc>().add(const LoadMyGroup()),
          );
        }
        if (group == null) {
          return _NoGroupYet(
            onCreate: () => _createGroup(context),
            onJoinByCode: () => _joinByCode(context),
            onScanQr: () => _scanQr(context),
            onInvitationAccepted: () => _reload(context),
          );
        }

        return _GroupHome(
          group: group,
          // Host tak boleh keluar (satu-satunya pemilik) — jangan sediakan
          // gerbang keluar; jalan keluarnya adalah hapus permanen grup.
          onLeaveGroup: group.isHost
              ? null
              : () => context.read<MyGroupBloc>().add(const LeaveGroupEvent()),
          onGroupDeleted: () =>
              context.read<MyGroupBloc>().add(const LoadMyGroup()),
          // Grup hilang saat tahap memuat ulang (host menghapus / dikeluarkan)
          // → muat ulang keadaan; blok akan mengosongkan bila server bilang
          // grup sudah tak ada.
          onGroupGone: () =>
              context.read<MyGroupBloc>().add(const LoadMyGroup()),
        );
      },
    );
  }
}

/// Kerangka isi tab saat grup sedang dimuat.
class _HomeLoading extends StatelessWidget {
  const _HomeLoading();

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
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          MediaQuery.paddingOf(context).top + QurafySpacing.space4,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        children: [
          block(148.0, 20.0),
          const SizedBox(height: QurafySpacing.space6),
          block(112.0, 20.0),
        ],
      ),
    );
  }
}

/// Pembungkus grup pengguna: ruang tunggu atau detail, tanpa app bar.
///
/// Halaman ini memakai header in-flow di dalam tahapnya (judul grup besar +
/// tombol pengaturan), jadi tidak perlu app bar terpisah. Isi sudah menangani
/// safe-area sendiri. [KhatamGroupStage] yang memilih lobby vs. detail sesuai
/// status grup.
class _GroupHome extends StatelessWidget {
  final KhatamGroup group;

  /// Gerbang keluar grup. `null` untuk host (tak boleh keluar) dan anggota
  /// tanpa aksi — diteruskan apa adanya ke [KhatamGroupStage].
  final VoidCallback? onLeaveGroup;

  /// Dipanggil setelah host menghapus grup — memuat ulang grup aktif agar tab
  /// kembali ke keadaan "belum punya grup".
  final VoidCallback onGroupDeleted;

  /// Dipanggil saat tahap menemukan grup sudah tak ada (`404`/`403`
  /// grup-hilang) — sama tujuannya: muat ulang agar tab kembali ke keadaan
  /// "belum punya grup".
  final VoidCallback onGroupGone;

  const _GroupHome({
    required this.group,
    required this.onLeaveGroup,
    required this.onGroupDeleted,
    required this.onGroupGone,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.paper,
      body: KhatamGroupStage(
        groupId: group.id,
        group: group,
        onLeaveGroup: onLeaveGroup,
        onGroupDeleted: onGroupDeleted,
        onGroupGone: onGroupGone,
      ),
    );
  }
}

/// Layar pembuka saat pengguna belum punya grup.
///
/// Satu permukaan fokus gelap di puncak (bahasa Khatam Plan) yang memuat judul,
/// pratinjau tampilan grup, dan **CTA utama** (buat grup) sekaligus — supaya
/// mata tidak berpindah-pindah. Di bawahnya hanya tersisa satu urusan lain:
/// gabung ke grup lewat kode atau QR, disajikan sebagai satu baris tenang.
class _NoGroupYet extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onJoinByCode;
  final VoidCallback onScanQr;
  final VoidCallback onInvitationAccepted;

  const _NoGroupYet({
    required this.onCreate,
    required this.onJoinByCode,
    required this.onScanQr,
    required this.onInvitationAccepted,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        MediaQuery.paddingOf(context).top + QurafySpacing.space4,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: [
        _EmptyHero(onCreate: onCreate),

        // Undangan pending (§3.20.19) tampil di atas segalanya: ini hal
        // terdekat yang bisa pengguna lakukan, dan Terima langsung memunculkan
        // grupnya tanpa lewat kode/QR.
        const SizedBox(height: QurafySpacing.space6),
        GroupInvitationsBlock(onAccepted: (_) => onInvitationAccepted()),

        const SizedBox(height: QurafySpacing.space4),

        // Dua cara membaca — baris ringkas berikon, tanpa kartu.
        Text(
          'DUA CARA MEMBACA',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.0,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: QurafySpacing.space1),
        _ModeRow(
          icon: LucideIcons.repeat2,
          mode: KhatamGroupMode.estafet,
          onTap: () =>
              GroupModeInfoSheet.show(context, KhatamGroupMode.estafet),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 54.0),
          child: Container(height: 1.0, color: colors.edgeSoft),
        ),
        _ModeRow(
          icon: LucideIcons.usersRound,
          mode: KhatamGroupMode.bersama,
          onTap: () =>
              GroupModeInfoSheet.show(context, KhatamGroupMode.bersama),
        ),

        const SizedBox(height: QurafySpacing.space8),

        // Satu-satunya urusan lain: gabung. Disajikan ringan, bukan deretan
        // tombol — tautan undangan bahkan tidak perlu di sini karena ia membuka
        // aplikasi sendiri lalu langsung menggabungkan pengguna.
        Text(
          'PUNYA UNDANGAN?',
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.0,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        _JoinStrip(onJoin: onJoinByCode, onScanQr: onScanQr),
        const SizedBox(height: QurafySpacing.space3),
        Center(
          child: Text(
            'Atau ketuk tautan undangan — kamu langsung masuk.',
            textAlign: TextAlign.center,
            style: typography.caption.copyWith(
              color: colors.faint,
              fontSize: 11.5,
            ),
          ),
        ),

        // ── Riwayat grup: daftar langsung di bawah kode/QR ──────────────
        // Bukan pintu masuk tersembunyi: grup-grup lampau ditampilkan apa
        // adanya di sini, supaya perjalanan pengguna tetap terlihat walau ia
        // sedang tidak punya grup aktif.
        const _HistorySection(),
      ],
    );
  }
}

/// Seksi riwayat grup di layar pembuka: judul + beberapa kartu grup lampau +
/// tombol "Lihat semua" ke halaman riwayat penuh.
///
/// Ditampilkan langsung (bukan di balik tombol) supaya perjalanan pengguna
/// tetap terlihat saat ia sedang tidak punya grup aktif. Bila belum ada riwayat
/// sama sekali, seksi ini menghilang seluruhnya — tak perlu ruang kosong.
class _HistorySection extends StatelessWidget {
  const _HistorySection();

  /// Jumlah grup lampau yang ditampilkan ringkas di layar pembuka.
  static const int _maxItems = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocProvider(
      create: (_) => GetIt.I<GroupHistoryBloc>()..add(const LoadGroupHistory()),
      child: BlocBuilder<GroupHistoryBloc, GroupHistoryState>(
        builder: (context, state) {
          final groups = state.summaries;
          if (groups.isEmpty) return const SizedBox.shrink();

          final shown = groups.take(_maxItems).toList();
          final hasMore = groups.length > shown.length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: QurafySpacing.space8),
              Row(
                children: [
                  Text(
                    'RIWAYAT GRUP',
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 10.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${groups.length} grup',
                    style: typography.caption.copyWith(
                      color: colors.faint,
                      fontSize: 11.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space3),
              for (var i = 0; i < shown.length; i++) ...[
                GroupHistoryCard(
                  summary: shown[i],
                  elevated: false,
                  onTap: () => context.push(
                    '${AppRouter.khatamGroupHistoryPath}/${shown[i].group.id}',
                  ),
                ),
                if (i < shown.length - 1)
                  const SizedBox(height: QurafySpacing.space3),
              ],
              if (hasMore) ...[
                const SizedBox(height: QurafySpacing.space3),
                _SeeAllHistory(
                  onTap: () => context.push(AppRouter.khatamGroupHistoryPath),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Tombol "Lihat semua riwayat" — selebar kartu, garis tipis, tenang.
class _SeeAllHistory extends StatelessWidget {
  final VoidCallback onTap;

  const _SeeAllHistory({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
            border: Border.all(color: colors.edge, width: 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.history, size: 15.0, color: colors.body),
              const SizedBox(width: 8.0),
              Text(
                'Lihat semua riwayat',
                style: typography.caption.copyWith(
                  color: colors.body,
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris gabung: dua jalan (kode & QR) sebagai sel tenang dalam satu wadah.
///
/// Sengaja bukan dua tombol penuh: aksi utama (buat grup) sudah ada di hero,
/// jadi di sini cukup satu kontrol ringan dengan dua pilihan.
class _JoinStrip extends StatelessWidget {
  final VoidCallback onJoin;
  final VoidCallback onScanQr;

  const _JoinStrip({required this.onJoin, required this.onScanQr});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Row(
        children: [
          Expanded(
            child: _JoinCell(
              icon: LucideIcons.keyRound,
              label: 'Masukkan kode',
              onTap: onJoin,
            ),
          ),
          Container(width: 1.0, height: 40.0, color: colors.edgeSoft),
          Expanded(
            child: _JoinCell(
              icon: LucideIcons.qrCode,
              label: 'Scan QR',
              onTap: onScanQr,
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu sel gabung: ikon + label dalam satu baris horizontal, rata tengah.
class _JoinCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _JoinCell({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17.0, color: colors.ink),
              const SizedBox(width: 8.0),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: colors.body,
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Permukaan gelap pembuka: judul + pratinjau tampilan grup + CTA utama.
class _EmptyHero extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyHero({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return QfPlanSurface(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 4.0,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
            ),
            child: const Text(
              'KHATAM BARENG',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.0,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 16.0),
          Text(
            'Satu khatam,\nbersama orang terdekat',
            style: typography.heading.copyWith(
              color: Colors.white,
              fontSize: 24.0,
              fontWeight: FontWeight.w700,
              height: 1.25,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 10.0),
          Text(
            'Tiap orang membaca di waktu dan ritmenya sendiri. Kemajuan '
            'kelompok terlihat tanpa harus saling mengawasi.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 13.0,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 22.0),
          const _GroupPreviewCard(),
          const SizedBox(height: 20.0),
          // Membuat grup = peran host — fitur Pro (`feature_keys.dart`).
          // Non-Pro melihat tombol ter-pudar + badge; tap membuka paywall.
          QfProFeatureWrapper(
            featureKey: FeatureKeys.groupKhatamHost,
            showBadge: true,
            child: _HeroCta(onPressed: onCreate),
          ),
        ],
      ),
    );
  }
}

/// CTA utama di dalam hero.
///
/// Tombol putih-penuh dengan teks gelap dan panah di kanan — kontras tenang di
/// atas gradasi gelap, bukan hijau menyala yang meneriakkan "tombol default".
class _HeroCta extends StatelessWidget {
  final VoidCallback onPressed;

  const _HeroCta({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 15.0),
          child: Row(
            children: [
              const Icon(
                LucideIcons.plus,
                size: 18.0,
                color: Color(0xFF0A0A0A),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  'Buat grup baru',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    color: const Color(0xFF0A0A0A),
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                LucideIcons.arrowRight,
                size: 18.0,
                color: Color(0xFF0A0A0A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pratinjau mini tampilan grup: tumpukan avatar + bilah kemajuan.
///
/// Murni ilustrasi (angka contoh), agar layar kosong tetap "bernyawa" dan
/// pengguna langsung paham wujud halaman grup. Avatar memakai foto contoh
/// (wajah muslim) yang dipangkas bulat — bukan inisial.
class _GroupPreviewCard extends StatelessWidget {
  const _GroupPreviewCard();

  /// Foto contoh anggota. Dipangkas `cover` + rata atas supaya wajah yang
  /// tampil, bukan badan/watermark di bagian bawah gambar.
  static const List<String> _photos = [
    'assets/images/1.jpeg',
    'assets/images/2.webp',
    'assets/images/4.webp',
    'assets/images/3.webp',
  ];

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 26.0 + (_photos.length - 1) * 15.0,
                height: 26.0,
                child: Stack(
                  children: [
                    for (var i = 0; i < _photos.length; i++)
                      Positioned(
                        left: i * 15.0,
                        child: Container(
                          width: 26.0,
                          height: 26.0,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                              width: 1.4,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              _photos[i],
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, _, _) => ColoredBox(
                                color: Colors.white.withValues(alpha: 0.14),
                                child: Icon(
                                  LucideIcons.user,
                                  size: 14.0,
                                  color: Colors.white.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  '4 anggota bergiliran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 12.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'KEMAJUAN KELOMPOK',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.45),
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Text(
                '62%',
                style: typography.heading.copyWith(
                  color: Colors.white,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(100.0),
            child: Stack(
              children: [
                Container(
                  height: 6.0,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                FractionallySizedBox(
                  widthFactor: 0.62,
                  child: Container(
                    height: 6.0,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
                      ),
                    ),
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

/// Baris ringkas satu cara membaca: ikon + judul + deskripsi + chevron.
class _ModeRow extends StatelessWidget {
  final IconData icon;
  final KhatamGroupMode mode;
  final VoidCallback onTap;

  const _ModeRow({required this.icon, required this.mode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38.0,
                height: 38.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                ),
                child: Icon(icon, size: 19.0, color: colors.muted),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 1.0),
                    Text(
                      mode.label,
                      style: typography.body.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.0,
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      mode.description,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Padding(
                padding: const EdgeInsets.only(top: 9.0),
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 18.0,
                  color: colors.faint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keadaan gagal memuat grup.
class _HomeError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _HomeError({required this.message, required this.onRetry});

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
            Icon(LucideIcons.cloudOff, size: 30.0, color: colors.muted),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              'Grup belum dapat dimuat',
              textAlign: TextAlign.center,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 17.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            QfButton(
              onPressed: onRetry,
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.md,
              label: 'Coba lagi',
            ),
          ],
        ),
      ),
    );
  }
}
