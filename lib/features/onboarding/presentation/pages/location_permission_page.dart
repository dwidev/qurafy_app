import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../cubit/location_permission_cubit.dart';
import '../cubit/location_permission_state.dart';

/// Halaman izin akses lokasi yang tampil sebelum masuk dashboard.
///
/// Setelah pengguna mengizinkan, timezone perangkat di-resolve lalu dikirim ke
/// `PUT /api/v1/me/timezone` (`docs/api-contract.md` §6.3). Langkah ini wajib.
///
/// Mengikuti design system (§11): calm editorial minimal, flat surface +
/// border, tanpa gradient/shadow/glow. Aksen hijau hanya di accent bar dan CTA.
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
    final typo = context.typography;
    final cubit = context.read<LocationPermissionCubit>();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo Qurafy sebagai branding di atas.
            Center(
              child: Container(
                width: 64.0,
                height: 64.0,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(18.0),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Center(
                  child: Container(
                    width: 40.0,
                    height: 40.0,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.0),
                      image: const DecorationImage(
                        image: AssetImage('assets/logo.png'),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: QurafySpacing.space4),

            // Header editorial: accent bar sebagai satu-satunya aksen visual.
            Center(
              child: Container(
                width: 48.0,
                height: 3.0,
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),

            const SizedBox(height: QurafySpacing.space4),

            Text(
              'Izinkan Akses Lokasi',
              textAlign: TextAlign.center,
              style: typo.fontVoice.copyWith(
                fontSize: 24.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
                height: 1.2,
                letterSpacing: -0.4,
              ),
            ),

            const SizedBox(height: 6.0),

            Text(
              'Qurafy memakai lokasi untuk menghitung jadwal sholat dan waktu '
              'adzan sesuai tempatmu berada — bukan perkiraan.',
              textAlign: TextAlign.center,
              style: typo.body.copyWith(
                fontSize: 14.0,
                color: colors.muted,
                height: 1.5,
              ),
            ),

            const SizedBox(height: QurafySpacing.space6),

            // Kartu manfaat: flat surface + border, tanpa shadow.
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: colors.edgeSoft, width: 1.0),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _Benefits.items.length; i++) ...[
                    if (i > 0) Divider(height: 1.0, color: colors.edgeSoft),
                    _BenefitRow(
                      icon: _Benefits.items[i].$1,
                      title: _Benefits.items[i].$2,
                      subtitle: _Benefits.items[i].$3,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: QurafySpacing.space4),

            // Zona waktu terdeteksi: netral, baris kecil.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.globe, size: 14.0, color: colors.muted),
                const SizedBox(width: 6.0),
                Text(
                  'Zona waktu: ${ready.timezone}',
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                  ),
                ),
              ],
            ),

            const SizedBox(height: QurafySpacing.space6),

            // CTA: gradasi hijau seperti progress bar.
            _GradientButton(
              label: isProcessing ? 'Memproses…' : 'Izinkan Akses Lokasi',
              onPressed: isProcessing ? null : cubit.allow,
            ),

            const SizedBox(height: QurafySpacing.space4),

            TextButton(
              onPressed: () => _showPrivacySheet(context),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 2.0,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Kebijakan privasi',
                style: typo.label.copyWith(
                  fontSize: 12.0,
                  color: colors.muted,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.faint,
                ),
              ),
            ),

            const SizedBox(height: QurafySpacing.space4),
          ],
        ),
      ),
    );
  }

  void _showPrivacySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PrivacySheet(),
    );
  }
}

/// Daftar manfaat lokasi — netral, ikon muted, CTA jadi satu-satunya aksen.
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
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 12.0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2.5),
            child: Icon(icon, size: 16.0, color: colors.muted),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: typo.label.copyWith(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 1.5),
                Text(
                  subtitle,
                  style: typo.caption.copyWith(
                    fontSize: 11.0,
                    color: colors.faint,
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

class _PrivacySheet extends StatelessWidget {
  const _PrivacySheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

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
              style: typo.heading.copyWith(
                fontSize: 18.0,
                fontWeight: FontWeight.w700,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'Lokasi hanya dipakai untuk menentukan zona waktu dan jadwal '
              'sholat. Kami tidak menyimpan riwayat posisimu dan tidak '
              'membagikan data lokasi ke pihak ketiga.',
              style: typo.body.copyWith(
                color: colors.body,
                fontSize: 14.0,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            _GradientButton(
              label: 'Mengerti',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: QurafySpacing.space2),
          ],
        ),
      ),
    );
  }
}

/// Tombol CTA dengan gradasi hijau segar khas Qurafy (sama dengan
/// [QfProgressBar]): `#22C55E → #15803D` di mode terang, `#86EFAC → #22C55E`
/// di mode gelap.
class _GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _GradientButton({required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final gradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: isDark
          ? const [Color(0xFF86EFAC), Color(0xFF22C55E)]
          : const [Color(0xFF22C55E), Color(0xFF15803D)],
    );

    final textColor = isDark ? const Color(0xFF052E14) : Colors.white;

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: onPressed == null
              ? LinearGradient(colors: [colors.edgeSoft, colors.edgeSoft])
              : gradient,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12.0),
          child: SizedBox(
            height: 48.0,
            child: Center(
              child: Text(
                label,
                style: typo.label.copyWith(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  color: onPressed == null ? colors.faint : textColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
