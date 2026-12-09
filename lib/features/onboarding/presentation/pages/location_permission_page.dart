import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/onboarding_permission_status.dart';
import '../cubit/location_permission_cubit.dart';
import '../cubit/location_permission_state.dart';

/// Halaman gabungan izin lokasi dan notifikasi setelah login.
///
/// Menampilkan status terkini kedua izin dalam satu [QfSurfaceCard] mengikuti
/// gaya [SettingsPage], satu CTA utama beraksen yang meminta izin berurutan
/// (lokasi dulu lalu notifikasi), jalur lewati untuk notifikasi, serta jalur
/// Buka Pengaturan bila izin ditolak permanen. Status disegarkan otomatis
/// setiap kali aplikasi kembali aktif.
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

class _LocationPermissionView extends StatefulWidget {
  final VoidCallback? onDone;

  const _LocationPermissionView({this.onDone});

  @override
  State<_LocationPermissionView> createState() =>
      _LocationPermissionViewState();
}

class _LocationPermissionViewState extends State<_LocationPermissionView> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _onAppResumed);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  /// Menyegarkan status izin saat aplikasi kembali ke depan atau pulang dari
  /// halaman pengaturan sistem.
  void _onAppResumed() {
    if (!mounted) return;
    context.read<LocationPermissionCubit>().refreshStatuses();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LocationPermissionCubit, LocationPermissionState>(
      listener: (context, state) {
        if (state is LocationPermissionDone) {
          widget.onDone?.call();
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

  /// Membangun isi halaman untuk state memuat atau siap.
  Widget _buildBody(BuildContext context, LocationPermissionState state) {
    if (state is LocationPermissionLoading || state is LocationPermissionDone) {
      return _LoadingView(label: context.l10n.onboardingPermissionsLoading);
    }

    final ready = state as LocationPermissionReady;
    final cubit = context.read<LocationPermissionCubit>();
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final secondaryAction = _resolveSecondaryAction(context, ready, cubit);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space6,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.onboardingPermissionsTitle,
                  style: typography.heading.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                l10n.onboardingPermissionsSubtitle,
                style: typography.body.copyWith(color: colors.muted),
              ),
              const SizedBox(height: QurafySpacing.space6),
              QfSectionLabel(l10n.onboardingPermissionsSectionLabel),
              const SizedBox(height: QurafySpacing.space2),
              _PermissionsCard(
                locationStatus: ready.locationStatus,
                notificationStatus: ready.notificationStatus,
                isProcessing: ready.isProcessing,
                onLocationTap: cubit.onLocationTileTap,
                onNotificationTap: cubit.onNotificationTileTap,
              ),
              if (ready.isLocationPermanentlyDenied) ...[
                const SizedBox(height: QurafySpacing.space3),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.onboardingPermissionLocationRequiredNote,
                    style: typography.label.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colors.body,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: QurafySpacing.space6),
              QfButton(
                label: _primaryCtaLabel(context, ready),
                onPressed: ready.isProcessing ? null : cubit.allow,
                variant: QfButtonVariant.primary,
                size: QfButtonSize.lg,
                expand: true,
              ),
              if (secondaryAction != null) ...[
                const SizedBox(height: QurafySpacing.space3),
                QfButton(
                  label: secondaryAction.$1,
                  onPressed: ready.isProcessing ? null : secondaryAction.$2,
                  variant: QfButtonVariant.secondary,
                  size: QfButtonSize.lg,
                  expand: true,
                ),
              ],
              const SizedBox(height: QurafySpacing.space4),
              _Footnote(
                timezone: ready.timezone,
                onPrivacyTap: () => _showPrivacySheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Menentukan label tombol utama sesuai kombinasi status izin terkini.
  String _primaryCtaLabel(BuildContext context, LocationPermissionReady ready) {
    final l10n = context.l10n;
    if (ready.isProcessing) return l10n.commonProcessing;
    if (ready.isLocationPermanentlyDenied) {
      return l10n.onboardingPermissionActionOpenSettings;
    }
    if (ready.isLocationGranted) {
      if (ready.notificationStatus == OnboardingPermissionStatus.notRequested) {
        return l10n.onboardingPermissionActionAllowNotification;
      }
      return l10n.commonContinue;
    }
    if (ready.locationStatus == OnboardingPermissionStatus.denied) {
      return l10n.onboardingPermissionActionAllowLocation;
    }
    return l10n.onboardingPermissionActionAllowAll;
  }

  /// Menentukan aksi sekunder (lewati notifikasi, coba lagi, atau buka
  /// pengaturan) bila relevan untuk state saat ini.
  (String, VoidCallback)? _resolveSecondaryAction(
    BuildContext context,
    LocationPermissionReady ready,
    LocationPermissionCubit cubit,
  ) {
    final l10n = context.l10n;
    if (ready.isLocationPermanentlyDenied) return null;
    if (ready.isLocationGranted) {
      if (ready.notificationStatus == OnboardingPermissionStatus.notRequested) {
        return (
          l10n.onboardingPermissionActionSkipNotification,
          cubit.skipNotification,
        );
      }
      if (ready.notificationStatus == OnboardingPermissionStatus.denied) {
        return (
          l10n.onboardingPermissionActionAllowNotification,
          cubit.onNotificationTileTap,
        );
      }
      if (ready.isNotificationPermanentlyDenied) {
        return (
          l10n.onboardingPermissionActionOpenSettings,
          cubit.openSettings,
        );
      }
      return null;
    }
    if (!ready.isNotificationGranted) {
      return (
        l10n.onboardingPermissionActionSkipNotification,
        cubit.skipNotification,
      );
    }
    return null;
  }

  /// Menampilkan sheet ringkas kebijakan privasi lokasi.
  void _showPrivacySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _PrivacySheet(),
    );
  }
}

/// Indikator muat dengan keterangan teks agar terbaca oleh pembaca layar.
class _LoadingView extends StatelessWidget {
  final String label;

  const _LoadingView({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Semantics(
      liveRegion: true,
      label: label,
      child: Center(
        child: Padding(
          padding: QurafySpacing.all6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: colors.ink),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: typography.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu [QfSurfaceCard] berisi baris Lokasi dan Notifikasi yang dipisah
/// garis tipis, mengikuti pola grup baris di `settings_page.dart`.
class _PermissionsCard extends StatelessWidget {
  final OnboardingPermissionStatus locationStatus;
  final OnboardingPermissionStatus notificationStatus;
  final bool isProcessing;
  final VoidCallback onLocationTap;
  final VoidCallback onNotificationTap;

  const _PermissionsCard({
    required this.locationStatus,
    required this.notificationStatus,
    required this.isProcessing,
    required this.onLocationTap,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return QfSurfaceCard(
      child: Column(
        children: [
          _PermissionRow(
            icon: LucideIcons.mapPin,
            title: l10n.onboardingPermissionLocationTitle,
            subtitle: l10n.onboardingPermissionLocationSubtitle,
            status: locationStatus,
            onTap:
                isProcessing ||
                    locationStatus == OnboardingPermissionStatus.granted
                ? null
                : onLocationTap,
          ),
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          _PermissionRow(
            icon: LucideIcons.bell,
            title: l10n.onboardingPermissionNotificationTitle,
            subtitle: l10n.onboardingPermissionNotificationSubtitle,
            status: notificationStatus,
            onTap:
                isProcessing ||
                    notificationStatus == OnboardingPermissionStatus.granted
                ? null
                : onNotificationTap,
          ),
        ],
      ),
    );
  }
}

/// Satu baris izin dengan kotak ikon netral, judul, penjelasan, dan status
/// teks biasa tanpa badge dekoratif agar tetap aman di layar 320dp.
class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final OnboardingPermissionStatus status;
  final VoidCallback? onTap;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final statusLabel = _statusLabel(context, status);
    final hint = _semanticHint(context, status);

    return Semantics(
      container: true,
      button: onTap != null,
      enabled: onTap != null,
      label: '$title, $statusLabel',
      hint: onTap != null ? hint : null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48.0),
          child: Padding(
            padding: QurafySpacing.all4,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36.0,
                    height: 36.0,
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(
                        QurafySpacing.radiusLg,
                      ),
                    ),
                    child: Icon(icon, size: 18.0, color: colors.ink),
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space1),
                      Text(
                        subtitle,
                        style: typography.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: colors.muted,
                        ),
                      ),
                      const SizedBox(height: QurafySpacing.space2),
                      Text(
                        statusLabel,
                        style: typography.label.copyWith(
                          fontWeight: FontWeight.w500,
                          color: _statusColor(context, status),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: QurafySpacing.space2),
                  ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(top: QurafySpacing.space2),
                      child: Icon(
                        LucideIcons.chevronRight,
                        size: 16.0,
                        color: colors.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Mengonversi [OnboardingPermissionStatus] menjadi label terlokalisasi.
  String _statusLabel(BuildContext context, OnboardingPermissionStatus value) {
    final l10n = context.l10n;
    switch (value) {
      case OnboardingPermissionStatus.notRequested:
        return l10n.onboardingPermissionStatusNotRequested;
      case OnboardingPermissionStatus.granted:
        return l10n.onboardingPermissionStatusGranted;
      case OnboardingPermissionStatus.denied:
        return l10n.onboardingPermissionStatusDenied;
      case OnboardingPermissionStatus.permanentlyDenied:
        return l10n.onboardingPermissionStatusPermanentlyDenied;
    }
  }

  /// Memilih warna teks netral berkontras AA sesuai status izin.
  Color _statusColor(BuildContext context, OnboardingPermissionStatus value) {
    final colors = context.colors;
    switch (value) {
      case OnboardingPermissionStatus.granted:
        return colors.ink;
      case OnboardingPermissionStatus.denied:
      case OnboardingPermissionStatus.permanentlyDenied:
        return colors.body;
      case OnboardingPermissionStatus.notRequested:
        return colors.muted;
    }
  }

  /// Memberikan petunjuk semantik aksi saat baris izin dapat diketuk.
  String _semanticHint(BuildContext context, OnboardingPermissionStatus value) {
    final l10n = context.l10n;
    if (value == OnboardingPermissionStatus.permanentlyDenied) {
      return l10n.onboardingPermissionOpenSettingsHint;
    }
    return l10n.onboardingPermissionRequestHint;
  }
}

/// Catatan kaki berisi zona waktu terdeteksi dan tautan kebijakan privasi
/// dengan area sentuh minimal 48x48.
class _Footnote extends StatelessWidget {
  final String timezone;
  final VoidCallback onPrivacyTap;

  const _Footnote({required this.timezone, required this.onPrivacyTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final style = typography.label.copyWith(
      fontWeight: FontWeight.w400,
      color: colors.muted,
    );

    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: QurafySpacing.space2,
        runSpacing: QurafySpacing.space1,
        children: [
          Text(context.l10n.locationTimezoneValue(timezone), style: style),
          Text('·', style: style),
          TextButton(
            onPressed: onPrivacyTap,
            style: TextButton.styleFrom(
              padding: QurafySpacing.horizontal2,
              minimumSize: const Size(48.0, 48.0),
              tapTargetSize: MaterialTapTargetSize.padded,
              foregroundColor: colors.muted,
            ),
            child: Text(
              context.l10n.locationPrivacyTitle,
              style: style.copyWith(
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.underline,
                decorationColor: colors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet penjelasan kebijakan privasi penggunaan zona waktu dan lokasi.
class _PrivacySheet extends StatelessWidget {
  const _PrivacySheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all6,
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
            Semantics(
              header: true,
              child: Text(
                context.l10n.locationPrivacyTitle,
                style: typography.heading.copyWith(color: colors.ink),
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              context.l10n.locationPrivacyBody,
              style: typography.body.copyWith(color: colors.body),
            ),
            const SizedBox(height: QurafySpacing.space6),
            QfButton(
              label: context.l10n.commonUnderstood,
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
