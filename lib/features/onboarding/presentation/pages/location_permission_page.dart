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
/// Susunannya mengikuti `docs/design-system.md`:
///
/// * **Header** memakai gradasi hero (§7.7) — satu-satunya keluarga gradasi
///   yang boleh dipakai di luar kartu Khatam gelap. Sebelumnya halaman ini
///   memakai accent bar 48×3 sebagai pengganti judul; bar itu dihapus karena
///   judul sudah membawa bobotnya sendiri lewat role `fontVoice`.
/// * **Kartu manfaat** memakai [QfSurfaceCard] — `surface`, radius 20, border
///   `edgeSoft` 1px, dan `qfCardShadow` (§7.2 + §1 "satu sumber bayangan").
/// * **CTA** memakai [QfButton] varian `primary` (§7.1: `accent` solid, radius
///   `radiusMd`, **tanpa gradient**). Tombol gradasi hijau buatan sendiri yang
///   sebelumnya dipakai di sini menyimpang dari §7.1 dan §5.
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
    final isProcessing = ready.isProcessing;
    final colors = context.colors;
    final typography = context.typography;
    final cubit = context.read<LocationPermissionCubit>();

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space6,
            QurafySpacing.space5,
            QurafySpacing.space6,
          ),
          child: ConstrainedBox(
            // Di tablet/lanskap lebar, isi tetap selebar kolom baca supaya
            // baris tidak melebar sampai sulit dipindai mata.
            constraints: const BoxConstraints(maxWidth: 420.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(timezone: ready.timezone),
                const SizedBox(height: QurafySpacing.space5),

                // Satu grup: judul kelompok lalu kartu manfaat.
                const _SectionLabel('Yang kamu dapatkan'),
                const SizedBox(height: QurafySpacing.space2),
                QfSurfaceCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < _Benefits.items.length; i++) ...[
                        if (i > 0) const _BenefitDivider(),
                        _BenefitRow(
                          icon: _Benefits.items[i].$1,
                          title: _Benefits.items[i].$2,
                          subtitle: _Benefits.items[i].$3,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: QurafySpacing.space5),

                // CTA utama: satu-satunya elemen bertekanan di layar ini,
                // sesuai §7.1 ("dipakai hemat, maksimal 1 per layar").
                //
                // Labelnya sengaja **berbeda** dari judul header. Saat
                // keduanya sama-sama "Izinkan akses lokasi", pengguna melihat
                // kalimat yang sama dua kali dalam satu layar tanpa tahu mana
                // yang harus ditekan — dan test pun tidak bisa membedakan
                // keduanya.
                QfButton(
                  label: isProcessing ? 'Memproses…' : 'Lanjutkan',
                  onPressed: isProcessing ? null : cubit.allow,
                  variant: QfButtonVariant.primary,
                  size: QfButtonSize.lg,
                  expand: true,
                ),

                const SizedBox(height: QurafySpacing.space3),

                // Penjelasan privasi tetap terbaca sebagai tautan, tapi dengan
                // area sentuh penuh 48pt — versi sebelumnya menyetel
                // `minimumSize: Size.zero` sehingga sasaran ketuknya di bawah
                // batas aksesibilitas.
                Center(
                  child: TextButton(
                    onPressed: () => _showPrivacySheet(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: QurafySpacing.space3,
                        vertical: QurafySpacing.space3,
                      ),
                      // `padded` inilah yang menjamin area ketuk 48pt; versi
                      // lama memakai `shrinkWrap` sehingga targetnya setinggi
                      // teks saja.
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: Text(
                      'Kebijakan privasi',
                      style: typography.label.copyWith(
                        color: colors.muted,
                        decoration: TextDecoration.underline,
                        decorationColor: colors.faint,
                      ),
                    ),
                  ),
                ),
              ],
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

/// Kepala halaman: logo, judul, kalimat penjelas, dan zona waktu terdeteksi.
///
/// Memakai gradasi hero (§7.7) dengan radius 24 dan tanpa border — gradasinya
/// sendiri yang memisahkan blok ini dari `paper` di belakangnya.
class _Header extends StatelessWidget {
  final String timezone;

  const _Header({required this.timezone});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space6,
        QurafySpacing.space5,
        QurafySpacing.space5,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.heroGradientStart, colors.heroGradientEnd],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Logo(),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Text(
                  'Sebelum mulai',
                  style: typography.label.copyWith(
                    color: colors.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'Izinkan akses lokasi',
            style: typography.fontVoice.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.ink,
              height: 1.25,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            'Qurafy memakai lokasi untuk menghitung jadwal sholat dan waktu '
            'adzan sesuai tempatmu berada — bukan perkiraan.',
            style: typography.body.copyWith(color: colors.muted, height: 1.5),
          ),
          const SizedBox(height: QurafySpacing.space4),
          // Zona waktu terdeteksi diletakkan di dalam header: ia konteks untuk
          // judul di atasnya, bukan baris terpisah yang mengambang di antara
          // dua blok.
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space3,
              vertical: QurafySpacing.space2,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
              border: Border.all(color: colors.edgeSoft, width: 1.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.globe, size: 14.0, color: colors.muted),
                const SizedBox(width: QurafySpacing.space2),
                Flexible(
                  child: Text(
                    'Zona waktu: $timezone',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.caption.copyWith(color: colors.muted),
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

/// Kotak logo. Radius memakai `radiusXl` (12) alih-alih angka 18 yang dulu
/// ditulis langsung di sini — 18 tidak ada di skala radius aplikasi.
class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 44.0,
      height: 44.0,
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Image.asset('assets/logo.png', fit: BoxFit.contain),
    );
  }
}

/// Label kelompok kecil di atas kartu.
///
/// Bentuknya sama dengan `QfSectionLabel` — sentence case, `muted`, 13/w500 —
/// hanya saja di sini perlu rata tengah mengikuti komposisi halaman.
class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Text(
      text,
      textAlign: TextAlign.center,
      style: context.typography.body.copyWith(
        color: colors.muted,
        fontSize: 13.0,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

/// Daftar manfaat lokasi.
class _Benefits {
  const _Benefits();

  static const items = <(IconData, String, String)>[
    (
      LucideIcons.sun,
      'Jadwal sholat akurat',
      'Dihitung dari posisimu, bukan estimasi',
    ),
    (
      LucideIcons.bell,
      'Waktu adzan tepat',
      'Berbunyi saat waktunya, sesuai kotamu',
    ),
    (
      LucideIcons.map,
      'Tanpa set manual',
      'Lokasi terdeteksi saat jadwal dimuat',
    ),
  ];
}

/// Garis pemisah antar-manfaat. Dibuat setipis `QfCardDivider` tapi tanpa
/// jarak vertikal, karena tiap baris sudah punya padding sendiri.
class _BenefitDivider extends StatelessWidget {
  const _BenefitDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Container(height: 1.0, color: context.colors.edgeSoft),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ikon ditaruh dalam kotak accent tipis supaya tiga baris manfaat
          // punya kolom visual yang rata, bukan ikon telanjang yang lebarnya
          // berbeda-beda.
          Container(
            width: 32.0,
            height: 32.0,
            decoration: BoxDecoration(
              color: colors.accentFaint,
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            child: Icon(icon, size: 16.0, color: colors.accentDeep),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typography.label.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typography.caption.copyWith(color: colors.faint),
                ),
              ],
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
