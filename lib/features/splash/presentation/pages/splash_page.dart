import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_router.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_bloc.dart';
import '../../../focus_lock/presentation/bloc/focus_lock_event.dart';
import '../../../onboarding/presentation/cubit/onboarding_gate_cubit.dart';
import '../../../onboarding/presentation/cubit/onboarding_intro_cubit.dart';
import '../../../onboarding/presentation/cubit/onboarding_gate_state.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../bloc/splash_bloc.dart';
import '../bloc/splash_event.dart';
import '../bloc/splash_state.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SplashBloc>(
          create: (_) => getIt<SplashBloc>()..add(const SplashAppStarted()),
        ),
        BlocProvider<OnboardingGateCubit>(
          create: (_) => getIt<OnboardingGateCubit>(),
        ),
        BlocProvider<OnboardingIntroCubit>.value(
          value: getIt<OnboardingIntroCubit>(),
        ),
      ],
      child: const _SplashPageView(),
    );
  }
}

class _SplashPageView extends StatefulWidget {
  const _SplashPageView();

  @override
  State<_SplashPageView> createState() => _SplashPageViewState();
}

class _SplashPageViewState extends State<_SplashPageView> {
  SplashState? _pendingState;
  bool _hasNavigated = false;
  Timer? _minDisplayTimer;

  @override
  void initState() {
    super.initState();
    // Shield hidup di level OS dan bertahan melewati force-quit, jadi saat app
    // dibuka dingin tidak ada sesi yang bisa dikaitkan dengannya. Reconcile
    // memastikan tidak ada shield yatim yang tertinggal.
    context.read<FocusLockBloc>().add(
      const FocusLockReconcileRequested(hasActiveSession: false),
    );

    // Ensure pleasant pacing (minimum 1.4s display) before auto-transit
    _minDisplayTimer = Timer(1400.ms, () {
      if (mounted && _pendingState != null) {
        _navigate(_pendingState!);
      }
    });
  }

  @override
  void dispose() {
    _minDisplayTimer?.cancel();
    super.dispose();
  }

  /// Mengarahkan ke layar berikutnya sesuai hasil pemeriksaan sesi.
  ///
  /// Saat pengguna terautentikasi, entitlement dimulai **sebelum** dashboard
  /// tampil: cache pengguna dipakai lebih dulu lalu disegarkan dari server,
  /// sehingga layar berikutnya membaca [EntitlementCubit] yang sudah terisi.
  /// Panggilannya sengaja tidak di-`await` supaya navigasi tidak tertahan
  /// jaringan.
  void _navigate(SplashState state) {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    // Perkenalan pemasangan pertama tampil sebelum login: keputusannya diambil
    // di sini supaya pengguna baru melihatnya sekali, lalu kembali ke splash
    // untuk lanjut ke login atau dashboard.
    if (!context.read<OnboardingIntroCubit>().state) {
      context.go(AppRouter.onboardingIntroPath);
      return;
    }

    if (state is SplashAuthenticated) {
      context.read<EntitlementCubit>().start(
        language: context.read<LocaleCubit>().state.code,
      );
      context.read<OnboardingGateCubit>().resolve();
    } else if (state is SplashUnauthenticated) {
      context.go(AppRouter.loginPath);
    }
  }

  void _onScreenTapped() {
    // Interactive: User can tap to proceed immediately if state is resolved
    if (_pendingState != null) {
      _navigate(_pendingState!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return BlocListener<SplashBloc, SplashState>(
      listener: (context, state) {
        _pendingState = state;
        if (_minDisplayTimer == null || !_minDisplayTimer!.isActive) {
          _navigate(state);
        }
      },
      child: BlocListener<OnboardingGateCubit, OnboardingGateState>(
        listener: (context, state) {
          if (state is OnboardingGateResolved) {
            context.go(
              state.showLocationPermission
                  ? AppRouter.locationPermissionPath
                  : AppRouter.dashboardPath,
            );
          }
        },
        child: GestureDetector(
          onTap: _onScreenTapped,
          behavior: HitTestBehavior.opaque,
          child: Scaffold(
            backgroundColor: colors.paper,
            body: Stack(
              children: [
                // 1. Subtle Ambient Breathing Aura
                Center(
                  child:
                      Container(
                            width: 260,
                            height: 260,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  colors.accent.withValues(
                                    alpha: isDark ? 0.12 : 0.07,
                                  ),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 1.0],
                              ),
                            ),
                          )
                          .animate(
                            onPlay: (controller) =>
                                controller.repeat(reverse: true),
                          )
                          .scale(
                            begin: const Offset(0.92, 0.92),
                            end: const Offset(1.08, 1.08),
                            duration: 2600.ms,
                            curve: Curves.easeInOutSine,
                          ),
                ),

                // 2. Main Center Branding
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Soft Emblem Logo Box
                      Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.3 : 0.04,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  image: DecorationImage(
                                    image: AssetImage("assets/logo.png"),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .animate()
                          .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                          .scale(
                            begin: const Offset(0.85, 0.85),
                            duration: 700.ms,
                            curve: Curves.easeOutCubic,
                          ),
                      const SizedBox(height: 24),

                      // Wordmark: Qurafy (Lora Serif)
                      Text(
                            'Qurafy',
                            style: typography.fontVoice.copyWith(
                              fontSize: 38,
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              letterSpacing: -0.5,
                            ),
                          )
                          .animate(delay: 200.ms)
                          .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                          .slideY(
                            begin: 0.18,
                            end: 0,
                            duration: 650.ms,
                            curve: Curves.easeOutCubic,
                          ),
                      const SizedBox(height: 8),

                      Text(
                            context.l10n.splashTagline,
                            style: typography.body.copyWith(
                              color: colors.muted,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.2,
                            ),
                          )
                          .animate(delay: 450.ms)
                          .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                          .slideY(
                            begin: 0.15,
                            end: 0,
                            duration: 600.ms,
                            curve: Curves.easeOutCubic,
                          ),
                    ],
                  ),
                ),

                // 3. Bottom Minimalist Indicator
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 48,
                  child:
                      Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: colors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  context.l10n.splashPreparing,
                                  style: typography.caption.copyWith(
                                    color: colors.faint,
                                    fontSize: 11,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          )
                          .animate(delay: 600.ms)
                          .fadeIn(duration: 600.ms, curve: Curves.easeOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
