import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../domain/entities/onboarding_permission_status.dart';
import '../cubit/onboarding_permission_cubit.dart';
import '../cubit/onboarding_permission_state.dart';

/// Overlay carousel dua slide (Lokasi lalu Notifikasi) yang tampil setelah
/// tombol Mulai Perjalanan dan sebelum halaman login ketika izin belum lengkap.
///
/// Tidak dapat ditutup lewat ketukan latar maupun tombol kembali sistem; hanya
/// tertutup ketika kedua izin selesai (atau notifikasi dilewati) lalu pengguna
/// mengetuk tombol Lanjut. Status disegarkan otomatis saat aplikasi kembali
/// aktif dari pengaturan sistem.
class OnboardingPermissionOverlay extends StatefulWidget {
  const OnboardingPermissionOverlay({super.key});

  /// Menampilkan overlay izin non-dismissible di atas navigator utama.
  ///
  /// Mengembalikan `true` saat overlay selesai dan ditutup lewat tombol Lanjut.
  static Future<bool?> show(
    BuildContext context, {
    required OnboardingPermissionCubit cubit,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.black.withValues(alpha: 0.56),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, _, _) =>
          BlocProvider<OnboardingPermissionCubit>.value(
            value: cubit,
            child: const OnboardingPermissionOverlay(),
          ),
      transitionBuilder: (dialogContext, animation, _, child) {
        if (MediaQuery.disableAnimationsOf(dialogContext)) return child;
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  @override
  State<OnboardingPermissionOverlay> createState() =>
      _OnboardingPermissionOverlayState();
}

class _OnboardingPermissionOverlayState
    extends State<OnboardingPermissionOverlay> {
  static const double _maxCardWidth = 400.0;
  static const double _baseSlideHeight = 300.0;
  static const double _permanentDenialSlideHeight = 396.0;
  static const double _minCardHeight = 280.0;
  static const double _maxCardHeightCap = 580.0;

  late final PageController _pageController;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    final initialState = context.read<OnboardingPermissionCubit>().state;
    final initialPage = initialState is OnboardingPermissionReady
        ? initialState.currentPage
        : OnboardingPermissionReady.locationSlideIndex;
    _pageController = PageController(initialPage: initialPage);
    _lifecycleListener = AppLifecycleListener(onResume: _onAppResumed);
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _pageController.dispose();
    super.dispose();
  }

  /// Menyegarkan status izin ketika pengguna kembali ke aplikasi atau pulang
  /// dari halaman pengaturan sistem.
  void _onAppResumed() {
    if (!mounted) return;
    context.read<OnboardingPermissionCubit>().refreshStatuses();
  }

  /// Menyelaraskan posisi [PageView] ketika cubit memindahkan slide otomatis.
  void _syncPageController(int targetPage) {
    if (!_pageController.hasClients) return;
    final currentPage = _pageController.page?.round();
    if (currentPage == targetPage) return;

    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(targetPage);
      return;
    }

    unawaited(
      _pageController.animateToPage(
        targetPage,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return PopScope(
      canPop: false,
      child: MultiBlocListener(
        listeners: [
          BlocListener<OnboardingPermissionCubit, OnboardingPermissionState>(
            listenWhen: (_, state) => state is OnboardingPermissionDone,
            listener: (context, _) {
              final navigator = Navigator.of(context);
              if (navigator.canPop()) {
                navigator.pop(true);
              }
            },
          ),
          BlocListener<OnboardingPermissionCubit, OnboardingPermissionState>(
            listenWhen: (previous, current) =>
                current is OnboardingPermissionReady &&
                (previous is! OnboardingPermissionReady ||
                    previous.currentPage != current.currentPage),
            listener: (context, state) {
              if (state is OnboardingPermissionReady) {
                _syncPageController(state.currentPage);
              }
            },
          ),
        ],
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final maxCardHeight =
                  (constraints.maxHeight - QurafySpacing.space4 * 2).clamp(
                    _minCardHeight,
                    _maxCardHeightCap,
                  );

              return Center(
                child: Padding(
                  padding: QurafySpacing.all4,
                  child: Semantics(
                    scopesRoute: true,
                    explicitChildNodes: true,
                    label: l10n.onboardingPermissionsTitle,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: _maxCardWidth,
                        maxHeight: maxCardHeight,
                      ),
                      child:
                          BlocBuilder<
                            OnboardingPermissionCubit,
                            OnboardingPermissionState
                          >(
                            builder: (context, state) {
                              if (state is! OnboardingPermissionReady) {
                                return const SizedBox.shrink();
                              }
                              final baseHeight =
                                  state.isLocationPermanentlyDenied
                                  ? _permanentDenialSlideHeight
                                  : _baseSlideHeight;
                              final slideHeight =
                                  baseHeight * textScale.clamp(1.0, 1.45);
                              return _OverlayCard(
                                state: state,
                                pageController: _pageController,
                                slideHeight: slideHeight,
                              );
                            },
                          ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Satu kartu permukaan tunggal mengikuti gaya `settings_page.dart`:
/// header `QfSectionLabel` + indikator langkah, carousel `PageView`, dan
/// footer indikator halaman + tombol Lanjut saat semua izin selesai.
class _OverlayCard extends StatelessWidget {
  final OnboardingPermissionReady state;
  final PageController pageController;
  final double slideHeight;

  const _OverlayCard({
    required this.state,
    required this.pageController,
    required this.slideHeight,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final cubit = context.read<OnboardingPermissionCubit>();
    final currentStep = state.currentPage + 1;

    return QfSurfaceCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: QurafySpacing.all4,
            child: QfSectionLabel(
              l10n.onboardingPermissionsSectionLabel,
              trailing: Semantics(
                label: l10n.onboardingPermissionStepSemantic(
                  currentStep,
                  OnboardingPermissionReady.slideCount,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    l10n.onboardingPermissionStepLabel(
                      currentStep,
                      OnboardingPermissionReady.slideCount,
                    ),
                    style: typography.label.copyWith(color: colors.muted),
                  ),
                ),
              ),
            ),
          ),
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          Flexible(
            child: SizedBox(
              height: slideHeight,
              child: PageView(
                controller: pageController,
                onPageChanged: cubit.onPageChanged,
                children: [
                  _LocationSlide(state: state),
                  _NotificationSlide(state: state),
                ],
              ),
            ),
          ),
          Divider(height: 1.0, thickness: 1.0, color: colors.edgeSoft),
          Padding(
            padding: QurafySpacing.all4,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OverlayPageDots(
                  count: OnboardingPermissionReady.slideCount,
                  activeIndex: state.currentPage,
                ),
                if (state.canFinish) ...[
                  const SizedBox(height: QurafySpacing.space3),
                  QfButton(
                    key: const ValueKey('onboarding_permission_finish_button'),
                    label: l10n.onboardingPermissionActionContinue,
                    onPressed: state.isProcessing ? null : cubit.finish,
                    variant: QfButtonVariant.primary,
                    size: QfButtonSize.lg,
                    expand: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide pertama: permintaan izin lokasi wajib dengan jalur Buka Pengaturan
/// dan opsi Lanjut ketika ditolak permanen.
class _LocationSlide extends StatelessWidget {
  final OnboardingPermissionReady state;

  const _LocationSlide({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<OnboardingPermissionCubit>();

    final List<Widget> actions = [];
    if (!state.isLocationGranted && !state.isLocationPermanentlyDenied) {
      actions.add(
        QfButton(
          key: const ValueKey('onboarding_permission_location_action'),
          label: state.isProcessing
              ? l10n.commonProcessing
              : l10n.onboardingPermissionActionAllowLocation,
          onPressed: state.isProcessing ? null : cubit.requestLocation,
          variant: QfButtonVariant.primary,
          size: QfButtonSize.lg,
          expand: true,
        ),
      );
    } else if (state.isLocationPermanentlyDenied) {
      actions.add(
        QfButton(
          key: const ValueKey('onboarding_permission_location_settings'),
          label: state.isProcessing
              ? l10n.commonProcessing
              : l10n.onboardingPermissionActionOpenSettings,
          onPressed: state.isProcessing ? null : cubit.openSettings,
          variant: state.canFinish
              ? QfButtonVariant.secondary
              : QfButtonVariant.primary,
          size: QfButtonSize.lg,
          expand: true,
        ),
      );
      if (!state.locationProceededAfterPermanentDenial) {
        actions.add(const SizedBox(height: QurafySpacing.space2));
        actions.add(
          QfButton(
            key: const ValueKey('onboarding_permission_location_continue'),
            label: l10n.onboardingPermissionActionContinue,
            onPressed: state.isProcessing
                ? null
                : cubit.proceedAfterLocationPermanentlyDenied,
            variant: QfButtonVariant.secondary,
            size: QfButtonSize.lg,
            expand: true,
          ),
        );
      }
    }

    return _PermissionSlideBody(
      icon: LucideIcons.mapPin,
      title: l10n.onboardingPermissionLocationTitle,
      description: l10n.onboardingPermissionLocationSubtitle,
      statusLabel: _statusLabel(context, state.locationStatus),
      statusColor: _statusColor(context, state.locationStatus),
      note: state.isLocationPermanentlyDenied
          ? l10n.onboardingPermissionLocationPermanentNote
          : null,
      actions: actions,
    );
  }
}

/// Slide kedua: permintaan izin notifikasi opsional dengan opsi lewati.
class _NotificationSlide extends StatelessWidget {
  final OnboardingPermissionReady state;

  const _NotificationSlide({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<OnboardingPermissionCubit>();

    final statusLabel =
        state.notificationSkipped && !state.isNotificationGranted
        ? l10n.onboardingPermissionStatusSkipped
        : _statusLabel(context, state.notificationStatus);
    final statusColor =
        state.notificationSkipped && !state.isNotificationGranted
        ? context.colors.muted
        : _statusColor(context, state.notificationStatus);

    final List<Widget> actions = [];
    if (!state.isNotificationResolved) {
      final isPermanent = state.isNotificationPermanentlyDenied;
      actions.add(
        QfButton(
          key: const ValueKey('onboarding_permission_notification_action'),
          label: state.isProcessing
              ? l10n.commonProcessing
              : (isPermanent
                    ? l10n.onboardingPermissionActionOpenSettings
                    : l10n.onboardingPermissionActionAllowNotification),
          onPressed: state.isProcessing
              ? null
              : (isPermanent ? cubit.openSettings : cubit.requestNotification),
          variant: QfButtonVariant.primary,
          size: QfButtonSize.lg,
          expand: true,
        ),
      );
      actions.add(const SizedBox(height: QurafySpacing.space2));
      actions.add(
        QfButton(
          key: const ValueKey('onboarding_permission_notification_skip'),
          label: l10n.onboardingPermissionActionSkipNotification,
          onPressed: state.isProcessing ? null : cubit.skipNotification,
          variant: QfButtonVariant.secondary,
          size: QfButtonSize.lg,
          expand: true,
        ),
      );
    } else if (!state.isLocationResolved) {
      actions.add(
        QfButton(
          key: const ValueKey('onboarding_permission_go_to_location'),
          label: l10n.onboardingPermissionActionGoToLocation,
          onPressed: state.isProcessing ? null : cubit.goToLocationSlide,
          variant: QfButtonVariant.primary,
          size: QfButtonSize.lg,
          expand: true,
        ),
      );
    } else if (state.isNotificationPermanentlyDenied) {
      actions.add(
        QfButton(
          key: const ValueKey('onboarding_permission_notification_settings'),
          label: state.isProcessing
              ? l10n.commonProcessing
              : l10n.onboardingPermissionActionOpenSettings,
          onPressed: state.isProcessing ? null : cubit.openSettings,
          variant: QfButtonVariant.secondary,
          size: QfButtonSize.lg,
          expand: true,
        ),
      );
    }

    final note = state.isNotificationResolved && !state.isLocationResolved
        ? l10n.onboardingPermissionLocationStillNeededNote
        : null;

    return _PermissionSlideBody(
      icon: LucideIcons.bell,
      title: l10n.onboardingPermissionNotificationTitle,
      description: l10n.onboardingPermissionNotificationSubtitle,
      statusLabel: statusLabel,
      statusColor: statusColor,
      note: note,
      actions: actions,
    );
  }
}

/// Tata letak isi satu slide izin: ikon netral, judul, status teks biasa,
/// deskripsi singkat, catatan opsional, dan tombol aksi dalam area gulir
/// sehingga aman pada lebar 320dp dan textScale 1.3.
class _PermissionSlideBody extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String statusLabel;
  final Color statusColor;
  final String? note;
  final List<Widget> actions;

  const _PermissionSlideBody({
    required this.icon,
    required this.title,
    required this.description,
    required this.statusLabel,
    required this.statusColor,
    required this.note,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SingleChildScrollView(
      padding: QurafySpacing.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 36.0,
                  height: 36.0,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
                  ),
                  child: Icon(icon, size: 18.0, color: colors.ink),
                ),
              ),
              const SizedBox(width: QurafySpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: typography.heading.copyWith(color: colors.ink),
                      ),
                    ),
                    const SizedBox(height: QurafySpacing.space1),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        statusLabel,
                        style: typography.label.copyWith(color: statusColor),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space3),
          Text(
            description,
            style: typography.body.copyWith(color: colors.muted),
          ),
          if (note != null) ...[
            const SizedBox(height: QurafySpacing.space2),
            Semantics(
              liveRegion: true,
              child: Text(
                note!,
                style: typography.label.copyWith(
                  fontWeight: FontWeight.w400,
                  color: colors.body,
                ),
              ),
            ),
          ],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: QurafySpacing.space4),
            ...actions,
          ],
        ],
      ),
    );
  }
}

/// Indikator titik halaman netral (tanpa warna aksen) untuk carousel dua slide.
class _OverlayPageDots extends StatelessWidget {
  final int count;
  final int activeIndex;

  const _OverlayPageDots({required this.count, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (index) {
          final isActive = index == activeIndex;
          return Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 0.0 : QurafySpacing.space2,
            ),
            child: AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: isActive ? QurafySpacing.space4 : 6.0,
              height: 6.0,
              decoration: BoxDecoration(
                color: isActive ? colors.ink : colors.muted,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
            ),
          );
        }),
      ),
    );
  }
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
