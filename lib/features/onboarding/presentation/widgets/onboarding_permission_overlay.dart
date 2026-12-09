import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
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
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, _, _) =>
          BlocProvider<OnboardingPermissionCubit>.value(
            value: cubit,
            child: const Material(
              type: MaterialType.transparency,
              child: OnboardingPermissionOverlay(),
            ),
          ),
      transitionBuilder: (dialogContext, animation, _, child) {
        if (MediaQuery.disableAnimationsOf(dialogContext)) return child;
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8.0 * curve.value,
            sigmaY: 8.0 * curve.value,
          ),
          child: FadeTransition(opacity: curve, child: child),
        );
      },
    );
  }

  @override
  State<OnboardingPermissionOverlay> createState() =>
      _OnboardingPermissionOverlayState();
}

class _OnboardingPermissionOverlayState
    extends State<OnboardingPermissionOverlay> {
  static const double _maxContentWidth = 400.0;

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
          child: Padding(
            padding: QurafySpacing.all5,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    scopesRoute: true,
                    explicitChildNodes: true,
                    label: l10n.onboardingPermissionsTitle,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _maxContentWidth,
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
                                return _OverlayContent(
                                  state: state,
                                  pageController: _pageController,
                                );
                              },
                            ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    key: const ValueKey('onboarding_permission_close'),
                    tooltip: l10n.commonClose,
                    onPressed: () => Navigator.of(context).pop(false),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44.0, 44.0),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(LucideIcons.x, size: 22.0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi overlay: satu kolom terpusat tanpa kartu. Konten slide langsung di
/// atas latar blur, dan hanya ada SATU tombol global di bawah carousel yang
/// labelnya mengikuti slide aktif dan status izin.
class _OverlayContent extends StatelessWidget {
  final OnboardingPermissionReady state;
  final PageController pageController;

  const _OverlayContent({required this.state, required this.pageController});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<OnboardingPermissionCubit>();
    final onLocationSlide =
        state.currentPage == OnboardingPermissionReady.locationSlideIndex;

    final label = _primaryLabel(
      context,
      state,
      onLocationSlide: onLocationSlide,
    );
    if (label == null) return const SizedBox.shrink();

    final action = _primaryAction(
      state,
      cubit,
      onLocationSlide: onLocationSlide,
    );
    final secondaryLabel = _secondaryLabel(
      context,
      state,
      onLocationSlide: onLocationSlide,
    );
    final secondaryAction = _secondaryAction(
      state,
      cubit,
      onLocationSlide: onLocationSlide,
    );

    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.45);
    final slideHeight = 260.0 * scale;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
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
          const SizedBox(height: QurafySpacing.space4),
          Semantics(
            label: l10n.onboardingPermissionStepSemantic(
              state.currentPage + 1,
              OnboardingPermissionReady.slideCount,
            ),
            child: ExcludeSemantics(
              child: Text(
                l10n.onboardingPermissionStepLabel(
                  state.currentPage + 1,
                  OnboardingPermissionReady.slideCount,
                ),
                style: context.typography.label.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space3),
          _OverlayPageDots(
            count: OnboardingPermissionReady.slideCount,
            activeIndex: state.currentPage,
          ),
          const SizedBox(height: QurafySpacing.space4),
          QfButton(
            key: const ValueKey('onboarding_permission_primary_action'),
            label: state.isProcessing ? l10n.commonProcessing : label,
            onPressed: state.isProcessing ? null : action,
            variant: QfButtonVariant.light,
            size: QfButtonSize.lg,
            expand: true,
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: QurafySpacing.space2),
            TextButton(
              key: const ValueKey('onboarding_permission_secondary_action'),
              onPressed: state.isProcessing ? null : secondaryAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(44.0, 44.0),
                foregroundColor: Colors.white,
                textStyle: const TextStyle(decoration: TextDecoration.none),
              ),
              child: Text(secondaryLabel),
            ),
          ],
        ],
      ),
    );
  }

  /// Label tombol global menurut slide aktif dan status kedua izin.
  String? _primaryLabel(
    BuildContext context,
    OnboardingPermissionReady state, {
    required bool onLocationSlide,
  }) {
    final l10n = context.l10n;

    if (state.isLocationPermanentlyDenied &&
        !state.locationProceededAfterPermanentDenial &&
        onLocationSlide) {
      return l10n.onboardingPermissionActionOpenSettings;
    }
    if (onLocationSlide && !state.isLocationResolved) {
      return l10n.onboardingPermissionActionAllowLocation;
    }
    if (!onLocationSlide && !state.isNotificationResolved) {
      return state.isNotificationPermanentlyDenied
          ? l10n.onboardingPermissionActionOpenSettings
          : l10n.onboardingPermissionActionEnableNotification;
    }
    if (state.canFinish) return l10n.onboardingPermissionActionContinue;
    return l10n.onboardingPermissionActionContinue;
  }

  VoidCallback _primaryAction(
    OnboardingPermissionReady state,
    OnboardingPermissionCubit cubit, {
    required bool onLocationSlide,
  }) {
    if (state.isLocationPermanentlyDenied &&
        !state.locationProceededAfterPermanentDenial &&
        onLocationSlide) {
      return cubit.openSettings;
    }
    if (onLocationSlide && !state.isLocationResolved) {
      return cubit.requestLocation;
    }
    if (!onLocationSlide && !state.isNotificationResolved) {
      return state.isNotificationPermanentlyDenied
          ? cubit.openSettings
          : cubit.requestNotification;
    }
    if (state.canFinish) return cubit.finish;
    return cubit.finish;
  }

  String? _secondaryLabel(
    BuildContext context,
    OnboardingPermissionReady state, {
    required bool onLocationSlide,
  }) {
    final l10n = context.l10n;
    if (!onLocationSlide && !state.isNotificationResolved) {
      return l10n.onboardingPermissionActionSkipNotification;
    }
    if (onLocationSlide &&
        state.isLocationPermanentlyDenied &&
        !state.locationProceededAfterPermanentDenial) {
      return l10n.onboardingPermissionActionContinue;
    }
    return null;
  }

  VoidCallback? _secondaryAction(
    OnboardingPermissionReady state,
    OnboardingPermissionCubit cubit, {
    required bool onLocationSlide,
  }) {
    if (!onLocationSlide && !state.isNotificationResolved) {
      return cubit.skipNotification;
    }
    if (onLocationSlide &&
        state.isLocationPermanentlyDenied &&
        !state.locationProceededAfterPermanentDenial) {
      return cubit.proceedAfterLocationPermanentlyDenied;
    }
    return null;
  }
}

/// Slide pertama: penjelasan izin lokasi. Tombol aksi ada di footer global.
class _LocationSlide extends StatelessWidget {
  final OnboardingPermissionReady state;

  const _LocationSlide({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final note = switch (state.locationStatus) {
      OnboardingPermissionStatus.permanentlyDenied =>
        l10n.onboardingPermissionLocationPermanentNote,
      OnboardingPermissionStatus.denied =>
        l10n.onboardingPermissionLocationDeniedNote,
      _ => null,
    };

    return _PermissionSlideBody(
      icon: LucideIcons.mapPin,
      title: l10n.onboardingPermissionLocationTitle,
      description: l10n.onboardingPermissionLocationSubtitle,
      statusLabel: _statusLabel(context, state.locationStatus),
      note: note,
    );
  }
}

/// Slide kedua: penjelasan izin notifikasi (selalu opsional). Tombol aksi ada
/// di footer global, termasuk opsi lewati.
class _NotificationSlide extends StatelessWidget {
  final OnboardingPermissionReady state;

  const _NotificationSlide({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final statusLabel =
        state.notificationSkipped && !state.isNotificationGranted
        ? l10n.onboardingPermissionStatusSkipped
        : _statusLabel(context, state.notificationStatus);

    return _PermissionSlideBody(
      icon: LucideIcons.bell,
      title: l10n.onboardingPermissionNotificationTitle,
      description: l10n.onboardingPermissionNotificationSubtitle,
      statusLabel: statusLabel,
      note: state.isNotificationResolved && !state.isLocationResolved
          ? l10n.onboardingPermissionLocationStillNeededNote
          : null,
    );
  }
}

/// Isi satu slide tanpa kartu: ikon netral polos, judul, status, deskripsi,
/// dan catatan opsional. Tidak ada tombol di dalam slide.
class _PermissionSlideBody extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String statusLabel;
  final String? note;

  const _PermissionSlideBody({
    required this.icon,
    required this.title,
    required this.description,
    required this.statusLabel,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Center(
      child: SingleChildScrollView(
        padding: QurafySpacing.all4,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ExcludeSemantics(
              child: Icon(icon, size: 40.0, color: Colors.white),
            ),
            const SizedBox(height: QurafySpacing.space4),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: typography.heading.copyWith(color: Colors.white),
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              statusLabel,
              textAlign: TextAlign.center,
              style: typography.label.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              description,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            if (note != null) ...[
              const SizedBox(height: QurafySpacing.space3),
              Semantics(
                liveRegion: true,
                child: Text(
                  note!,
                  textAlign: TextAlign.center,
                  style: typography.label.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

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
