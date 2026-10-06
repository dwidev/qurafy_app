import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../cubit/group_dummy_data.dart';
import '../cubit/my_group/my_group_cubit.dart';

/// Halaman penuh untuk memilih skenario demo (tanpa API).
///
/// Menggantikan sheet "Simulasi state" yang isinya sudah terlalu panjang untuk
/// digulir di lembar bawah. Satu tempat, dikelompokkan per alur: **Flow create**,
/// **Flow grup jalan**, dan **Kondisi app**. Tiap pilihan menutup halaman lalu
/// meminta cubit memuat ulang dengan skenario itu.
class DebugStatePage extends StatelessWidget {
  final ValueChanged<GroupScenario> onPickCreate;
  final ValueChanged<GroupTurnScenario> onPickTurn;
  final ValueChanged<GroupDetailScenario> onPickDetail;

  const DebugStatePage({
    super.key,
    required this.onPickCreate,
    required this.onPickTurn,
    required this.onPickDetail,
  });

  /// Membuka halaman penuh. Tiap callback sama dengan pilihan pengguna; halaman
  /// ini hanya menyajikan pilihannya.
  static Future<void> show(
    BuildContext context, {
    required ValueChanged<GroupScenario> onPickCreate,
    required ValueChanged<GroupTurnScenario> onPickTurn,
    required ValueChanged<GroupDetailScenario> onPickDetail,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DebugStatePage(
          onPickCreate: onPickCreate,
          onPickTurn: onPickTurn,
          onPickDetail: onPickDetail,
        ),
      ),
    );
  }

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
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          'Simulasi state',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space2,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        children: [
          Row(
            children: [
              Icon(LucideIcons.flaskConical, size: 15.0, color: colors.muted),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  'Keadaan UI demo, tanpa API — pilih satu untuk memaksanya.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space5),

          // ── Kelompok 1: alur membuat & masuk grup ─────────────────────
          _DebugGroup(
            title: 'Flow create',
            onTap: (key) {
              Navigator.of(context).pop();
              onPickCreate(GroupScenario.values.byName(key));
            },
            options: {
              for (final e in _createOptions.entries) e.key.name: e.value,
            },
          ),
          const SizedBox(height: QurafySpacing.space6),

          // ── Kelompok 2: giliran saat grup sudah berjalan ──────────────
          _DebugGroup(
            title: 'Flow grup jalan',
            onTap: (key) {
              Navigator.of(context).pop();
              onPickTurn(GroupTurnScenario.values.byName(key));
            },
            options: {
              for (final e in _turnOptions.entries) e.key.name: e.value,
            },
          ),
          const SizedBox(height: QurafySpacing.space6),

          // ── Kelompok 3: kondisi aplikasi (galat, tepi, akhir alur) ────
          _DebugGroup(
            title: 'Kondisi app',
            onTap: (key) {
              Navigator.of(context).pop();
              onPickDetail(GroupDetailScenario.values.byName(key));
            },
            options: {for (final e in _appOptions.entries) e.key.name: e.value},
          ),
        ],
      ),
    );
  }
}

/// Alur membuat & masuk grup.
const Map<GroupScenario, (String, String)> _createOptions = {
  GroupScenario.member: (
    'Anggota (langsung lihat)',
    'Detail grup langsung tampil tanpa layar pembuka.',
  ),
  GroupScenario.memberWaiting: (
    'Anggota menunggu host',
    'Ruang tunggu sisi anggota: lihat siapa saja, tunggu host mulai.',
  ),
  GroupScenario.empty: (
    'Belum punya grup',
    'Layar pembuka: buat grup atau gabung dengan kode.',
  ),
  GroupScenario.newHost: (
    'Host baru buat grup',
    'Ruang tunggu host: undang lewat QR, tautan, atau kode.',
  ),
};

/// Giliran saat grup sudah berjalan (Estafet).
const Map<GroupTurnScenario, (String, String)> _turnOptions = {
  GroupTurnScenario.normal: (
    'Giliranku berjalan',
    'Bagian hari ini milikku dan sedang berjalan (tombol baca aktif).',
  ),
  GroupTurnScenario.myTurnDone: (
    'Giliranku selesai',
    'Bagian hari ini sudah aku tuntaskan (tombol baca lagi).',
  ),
  GroupTurnScenario.myTurnScheduled: (
    'Giliranku terjadwal',
    'Bagianku hari ini belum jamnya. Tanpa tombol baca.',
  ),
  GroupTurnScenario.otherRunning: (
    'Sedang giliran orang lain',
    'Bagian hari ini dipegang Aisyah. Tanpa tombol baca untukku.',
  ),
  GroupTurnScenario.noneToday: (
    'Tak ada giliran hari ini',
    'Tak ada yang berjalan dan aku tak punya bagian hari ini.',
  ),
};

/// Kondisi aplikasi: galat, keadaan tepi, dan akhir alur.
///
/// Semuanya khusus **grup Estafet** — grup Bersama sengaja belum masuk di sini
/// karena UI-nya akan disusun terpisah.
const Map<GroupDetailScenario, (String, String)> _appOptions = {
  GroupDetailScenario.error: (
    'Gagal memuat',
    'Layar galat + tombol "Coba lagi", bukan kerangka memuat.',
  ),
  GroupDetailScenario.targetPassed: (
    'Target terlewat',
    'Fakta hari jadi "lewat target", bukan "0 hari lagi".',
  ),
  GroupDetailScenario.estafetComplete: (
    'Khatam berhasil',
    'Semua porsi tuntas: kartu perayaan menggantikan papan giliran.',
  ),
  // Catatan: keadaan "ruang tunggu" sengaja tidak diulang di sini — sudah ada
  // di "Flow create" sebagai "Anggota menunggu host" (GroupScenario
  // .memberWaiting) dan "Host baru buat grup". Dua jalan ke satu tampilan yang
  // sama hanya menambah kebingungan.
  GroupDetailScenario.normal: (
    'Kembalikan ke normal',
    'Buang semua paksaan skenario dan muat data contoh apa adanya.',
  ),
};

/// Satu kelompok skenario: judul kecil + deret kartu opsi.
class _DebugGroup extends StatelessWidget {
  final String title;
  final Map<String, (String, String)> options;
  final ValueChanged<String> onTap;

  const _DebugGroup({
    required this.title,
    required this.options,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final keys = options.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: QurafySpacing.space3),
        for (final key in keys) ...[
          _DebugOption(
            title: options[key]!.$1,
            subtitle: options[key]!.$2,
            onTap: () => onTap(key),
          ),
          if (key != keys.last) const SizedBox(height: QurafySpacing.space2),
        ],
      ],
    );
  }
}

/// Satu kartu pilihan debug.
class _DebugOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DebugOption({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: QurafySpacing.all3,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: colors.edge, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: typography.body.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 2.0),
            Text(
              subtitle,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
