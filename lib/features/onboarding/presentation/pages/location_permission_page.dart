import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../cubit/location_permission_cubit.dart';
import '../cubit/location_permission_state.dart';

/// Halaman izin akses lokasi yang tampil sebelum masuk dashboard.
///
/// Setelah pengguna mengizinkan, timezone perangkat di-resolve lalu dikirim ke
/// `PUT /api/v1/me/timezone` (`docs/api-contract.md` §6.3). Langkah ini wajib.
///
/// ## Arah desain: satu aksen per layar
///
/// Hijau hanya muncul di tombol utama, karena itu satu-satunya hal yang
/// diminta dari pengguna. Penanda lain — ikon manfaat, zona waktu, tautan
/// privasi — memakai nada netral (`ink`, `muted`, `edgeSoft`), mengikuti
/// `SettingsItem` (`settings_widgets.dart`) yang kotak ikonnya netral dan
/// menyisakan satu baris beraksen untuk Pro saja.
///
/// Rancangan sebelumnya memberi kotak ikon hijau muda di tiap baris, lencana
/// hijau, latar header hijau, dan tombol hijau sekaligus — empat nada aksen
/// dalam satu layar, sehingga tidak ada yang benar-benar menonjol.
///
/// Bahan yang dipakai semuanya dari design system: [QfSurfaceCard] (§7.2) dan
/// [QfButton] `primary` (§7.1: `accent` solid, radius `radiusMd`, tanpa
/// gradient), dengan token `QurafySpacing` dan role typography.
class LocationPermissionPage extends StatelessWidget {
  final VoidCallback? onDone;

  const LocationPermissionPage({super.key, this.onDone});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<LocationPermissionCubit>(),
      child: _LocationPermissionView(onDone: onDone),
    );
  }
}

class _LocationPermissionView extends StatelessWidget {
  final VoidCallback? onDone;

  const _LocationPermissionView({this.onDone});

  @override
  Widget build(BuildContext context) {
    return BlocListener<LocationPermissionCubit, LocationPermissionState>(
      listener: (context, state) {
        if (state is LocationPermissionDone) {
          onDone?.call();
        }
      },
      child: BlocBuilder<LocationPermissionCubit, LocationPermissionState>(
        builder: (context, state) {
          return Scaffold(
            backgroundColor: context.colors.paper,
            body: SafeArea(child: _buildBody(context, state)),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, LocationPermissionState state) {
    // `Done` hanya muncul sesaat sebelum listener menavigasi; tidak ada yang
    // perlu dirender.
    if (state is LocationPermissionLoading || state is LocationPermissionDone) {
      return const Center(child: CircularProgressIndicator());
    }

    final ready = state as LocationPermissionReady;
    final cubit = context.read<LocationPermissionCubit>();

    // Komposisi terpusat: logo, judul, satu kartu, lalu aksi — satu blok
    // simetris di tengah layar.
    //
    // Bahasa visualnya tetap milik halaman form aplikasi ini (Buat Khatam
    // Bareng, Habit Baru): judul Inter 22/w600, kartu `QfFormCard` berjudul
    // dengan pemisah `edgeSoft` tipis, dan satu CTA gelap. Yang diubah hanya
    // perataan — bukan gayanya — supaya layar izin ini terasa satu keluarga
    // dengan form, tapi tetap punya momen sendiri sebagai layar pembuka.
    //
    // `ConstrainedBox(minHeight)` + `Center` membuat blok benar-benar terpusat
    // di layar tinggi, sementara `SingleChildScrollView` menjaganya tetap utuh
    // di layar pendek (tidak ada isi yang terpotong).
    return LayoutBuilder(
      builder: (context, constraints) {
        const horizontal = QurafySpacing.space5;
        final vertical = constraints.maxHeight < 640
            ? QurafySpacing.space4
            : QurafySpacing.space5;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: horizontal)
              .copyWith(top: vertical, bottom: vertical),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - vertical * 2).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                // Kolom baca: di tablet isi tidak melebar sampai sulit dipindai.
                constraints: const BoxConstraints(maxWidth: 400.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _BrandMark(),
                    const SizedBox(height: QurafySpacing.space5),
                    const _Headline(),
                    const SizedBox(height: QurafySpacing.space5),
                    const _DataCard(),
                    const SizedBox(height: QurafySpacing.space5),

                    // Satu-satunya elemen tegas di layar — dan bukan hijau.
                    // `dark` sudah jadi pola CTA utama aplikasi ini.
                    QfButton(
                      label: ready.isProcessing ? 'Memproses…' : 'Lanjutkan',
                      onPressed: ready.isProcessing ? null : cubit.allow,
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.lg,
                      expand: true,
                    ),
                    const SizedBox(height: QurafySpacing.space3),
                    _Footnote(
                      timezone: ready.timezone,
                      onPrivacyTap: () => _showPrivacySheet(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPrivacySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _PrivacySheet(),
    );
  }
}

/// Logo aplikasi, terpusat — tanpa tulisan nama di bawahnya.
///
/// Satu-satunya penanda merek di layar ini. Ukurannya kecil dan netral
/// (permukaan `surface` + garis `edgeSoft`) supaya berfungsi sebagai penanda
/// identitas, bukan hiasan.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: Container(
        width: 56.0,
        height: 56.0,
        padding: const EdgeInsets.all(10.0),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
          boxShadow: qfCardShadow(context),
        ),
        child: Image.asset('assets/logo.png', fit: BoxFit.contain),
      ),
    );
  }
}

/// Judul dan satu kalimat pengantar, terpusat.
///
/// Judul tetap memakai role `heading` (Inter) 22/w600 — ukuran dan bobot yang
/// sama dengan judul halaman form. Lora sengaja tidak dipakai: halaman form
/// aplikasi ini tidak memakainya, dan campuran dua keluarga huruf membuat
/// layar ini terasa dari aplikasi lain.
class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      children: [
        Text(
          'Aktifkan lokasi',
          textAlign: TextAlign.center,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontSize: 22.0,
            fontWeight: FontWeight.w600,
            height: 1.25,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 6.0),
        Text(
          'Supaya jadwal sholat dan pengingat bacaan tepat di tempatmu, '
          'Qurafy perlu tahu zona waktumu.',
          textAlign: TextAlign.center,
          style: typography.body.copyWith(
            color: colors.muted,
            fontSize: 13.5,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

/// Satu kartu berisi tiga baris berpemisah — tanpa judul kartu.
///
/// Memakai [QfSurfaceCard] supaya identik dengan kartu lain di aplikasi:
/// permukaan `surface`, radius 20, bayangan halus. Tiap baris sudah punya
/// judul dan keterangan sendiri, sehingga judul kartu hanya mengulang hal yang
/// sama.
class _DataCard extends StatelessWidget {
  const _DataCard();

  static const _items = <(IconData, String, String)>[
    (
      LucideIcons.clock,
      'Zona waktu',
      'Dipakai untuk jadwal sholat dan pengingat bacaan.',
    ),
    (
      LucideIcons.mapPinOff,
      'Titik lokasi',
      'Tidak dibaca, jadi posisimu tidak dilacak.',
    ),
    (
      LucideIcons.database,
      'Data yang disimpan',
      'Hanya zona waktu — tanpa alamat atau kota.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return QfSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space2),
      child: Column(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: colors.edgeSoft,
                indent: QurafySpacing.space4,
                endIndent: QurafySpacing.space4,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space4,
                vertical: QurafySpacing.space3,
              ),
              child: _DataRow(
                icon: _items[i].$1,
                title: _items[i].$2,
                subtitle: _items[i].$3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris data: ikon, judul, dan keterangan.
///
/// Tanpa penanda centang/silang di kanan — kalimatnya sudah menyatakan sendiri
/// mana yang dipakai dan mana yang tidak, jadi lambang status hanya menambah
/// satu lapis isyarat untuk hal yang sama.
class _DataRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _DataRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2.0),
          child: Icon(icon, size: 16.0, color: colors.muted),
        ),
        const SizedBox(width: QurafySpacing.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 3.0),
              Text(
                subtitle,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Catatan kaki: zona waktu terdeteksi dan tautan privasi dalam satu baris
/// rendah, dipisah titik tengah.
///
/// Keduanya sekunder, jadi tidak pantas mendapat kartu, lencana, atau warna
/// sendiri — cukup `caption` + `muted`.
class _Footnote extends StatelessWidget {
  final String timezone;
  final VoidCallback onPrivacyTap;

  const _Footnote({required this.timezone, required this.onPrivacyTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final style = typography.caption.copyWith(color: colors.muted);

    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: QurafySpacing.space2,
        runSpacing: QurafySpacing.space1,
        children: [
          Text('Zona waktu: $timezone', style: style),
          Text('·', style: style.copyWith(color: colors.faint)),
          // Target ketuk tetap 48pt meski teksnya kecil: label terlihat
          // sekunder, tapi jangan sampai sulit ditekan.
          TextButton(
            onPressed: onPrivacyTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space2,
              ),
              minimumSize: const Size(0, 48.0),
              tapTargetSize: MaterialTapTargetSize.padded,
              foregroundColor: colors.muted,
            ),
            child: Text(
              'Kebijakan privasi',
              style: style.copyWith(
                decoration: TextDecoration.underline,
                decorationColor: colors.faint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacySheet extends StatelessWidget {
  const _PrivacySheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(QurafySpacing.radiusXl),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kebijakan privasi',
              // Role `heading` dengan bobot bawaan — dulu ditimpa 18/w700,
              // bobot yang tidak dipakai role mana pun di aplikasi ini.
              style: typography.heading.copyWith(color: colors.ink),
            ),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'Lokasi hanya dipakai untuk menentukan zona waktu dan jadwal '
              'sholat. Kami tidak menyimpan riwayat posisimu dan tidak '
              'membagikan data lokasi ke pihak ketiga.',
              style: typography.body.copyWith(color: colors.body, height: 1.5),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(
              label: 'Mengerti',
              onPressed: () => Navigator.of(context).pop(),
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.lg,
              expand: true,
            ),
            const SizedBox(height: QurafySpacing.space2),
          ],
        ),
      ),
    );
  }
}
