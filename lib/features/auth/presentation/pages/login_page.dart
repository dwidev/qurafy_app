import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_loading_dialog.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../../core/widgets/quran_marquee.dart';
import '../../../onboarding/presentation/cubit/onboarding_gate_cubit.dart';
import '../../../onboarding/presentation/cubit/onboarding_gate_state.dart';
import '../../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../../subscription/presentation/pro_promo_gate.dart';
import '../../../legal/presentation/pages/legal_page.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late TapGestureRecognizer _tosRecognizer;
  late TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _tosRecognizer = TapGestureRecognizer()
      ..onTap = () {
        context.push(LegalPage.termsPath);
      };
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () {
        context.push(LegalPage.privacyPath);
      };
  }

  @override
  void dispose() {
    _tosRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  /// Menentukan tujuan setelah gate onboarding selesai.
  ///
  /// Status entitlement yang belum pasti ditunggu sebentar (maks.
  /// [proPromotionResolveTimeout]) supaya pengguna Gratis tetap melihat promo
  /// pada sesi pertama, tanpa membuat pengguna Pro melihatnya.
  Future<void> _goAfterAuth(bool showLocationPermission) async {
    if (showLocationPermission) {
      context.go(AppRouter.locationPermissionPath);
      return;
    }

    final entitlement = await resolvedEntitlementForPromotion(
      context.read<EntitlementCubit>(),
      language: getIt<LocaleCubit>().state.code,
    );
    if (!mounted) return;
    context.go(AppRouter.destinationAfterAuth(entitlement));
  }

  /// Pesan siap tampil untuk kegagalan masuk. Kode auth yang stabil dipetakan
  /// ke copy lokal; kode lain (mis. dari Firebase) memakai pesan aslinya.
  String _authMessage(AuthFailureState state) {
    final l10n = context.l10n;
    return switch (state.code) {
      'AUTH_SIGN_IN_CANCELLED' => l10n.authSignInCancelled,
      'AUTH_ACCESS_DENIED' => l10n.authSignInDenied,
      'AUTH_NETWORK_ERROR' => l10n.authNetworkError,
      'AUTH_SESSION_EXPIRED' => l10n.authSessionExpired,
      'AUTH_ID_TOKEN_MISSING' => l10n.authIdTokenMissing,
      'AUTH_SIGN_IN_FAILED' => l10n.authSignInFailed,
      'NETWORK_ERROR' => l10n.errorNetwork,
      'CACHE_ERROR' => l10n.errorCache,
      'UNAUTHORIZED' => l10n.errorSessionExpired,
      _ => state.message.isNotEmpty ? state.message : l10n.errorGeneric,
    };
  }

  static const List<String> _marqueeVerses = [
    'إِنَّا نَحْنُ نَزَّلْنَا الذِّكْرَ وَإِنَّا لَهُ لَحَافِظُونَ',
    'كِتَابٌ أَنْزَلْنَاهُ إِلَيْكَ مُبَارَكٌ لِيَدَّبَّرُوا آيَاتِهِ',
    'وَنُنَزِّلُ مِنَ الْقُرْآنِ مَا هُوَ شِفَاءٌ وَرَحْمَةٌ لِلْمُؤْمِنِينَ',
    'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    'إِنَّ هَذَا الْقُرْآنَ يَهْدِي لِلَّتِي هِيَ أَقْوَمُ',
    'وَلَقَدْ يَسَّرْنَا الْقُرْآنَ لِلذِّكْرِ فَهَلْ مِنْ مُدَّكِرٍ',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return BlocProvider<OnboardingGateCubit>(
      create: (_) => getIt<OnboardingGateCubit>(),
      child: BlocListener<OnboardingGateCubit, OnboardingGateState>(
        listener: (context, state) {
          if (state is OnboardingGateResolved) {
            unawaited(_goAfterAuth(state.showLocationPermission));
          }
        },
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthLoading) {
              QfLoadingDialog.show(context);
            } else {
              QfLoadingDialog.hide(context);
            }

            if (state is Authenticated) {
              context.read<OnboardingGateCubit>().resolve();
            } else if (state is AuthFailureState) {
              QfSnackBar.error(context, _authMessage(state));
            }
          },
          builder: (context, state) {
            return Scaffold(
              backgroundColor: colors.paper,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: MediaQuery.of(context).size.height * 0.4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors.accent.withValues(
                              alpha: isDark ? 0.25 : 0.15,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            colors.paper.withValues(alpha: 0.5),
                            colors.paper,
                          ],
                          stops: const [0.0, 0.6, 1.0],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(flex: 2),
                        Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.translate(
                                offset: const Offset(0, 60.0),
                                child: QfQuranMarquee(
                                  verses: _marqueeVerses,
                                  opacity: isDark ? 0.04 : 0.05,
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Qurafy',
                                    style: typography.fontVoice.copyWith(
                                      fontSize: 70,
                                    ),
                                  ),
                                  const SizedBox(height: QurafySpacing.space1),
                                  Text(
                                    context.l10n.loginTagline,
                                    textAlign: TextAlign.center,
                                    style: typography.fontVoice.copyWith(
                                      color: colors.body.withValues(alpha: 0.8),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Spacer(flex: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space6,
                          ),
                          child: Column(
                            children: [
                              _AuthButton(
                                label: context.l10n.loginContinueGoogle,
                                isGoogle: true,
                                onPressed: () {
                                  context.read<AuthBloc>().add(
                                    const AuthGoogleSignInRequested(),
                                  );
                                },
                              ),
                              const SizedBox(height: QurafySpacing.space3),
                              _AuthButton(
                                label: context.l10n.loginContinueApple,
                                isGoogle: false,
                                onPressed: () {
                                  QfSnackBar.show(
                                    context,
                                    context.l10n.loginAppleComingSoon,
                                  );
                                },
                              ),
                              const SizedBox(height: QurafySpacing.space3),
                              // Jalur guest: baca Quran tanpa membuat akun.
                              // Diperkecil (caption, padding tipis) agar tidak
                              // jomplang di samping tombol Google/Apple besar.
                              TextButton(
                                onPressed: () =>
                                    context.push(AppRouter.guestQuranPath),
                                style: TextButton.styleFrom(
                                  foregroundColor: colors.accent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: QurafySpacing.space3,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  context.l10n.loginGuestQuran,
                                  style: typography.caption.copyWith(
                                    color: colors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: QurafySpacing.space6),
                              Text.rich(
                                TextSpan(
                                  text: context.l10n.loginTermsPrefix,
                                  style: typography.caption.copyWith(
                                    color: colors.muted,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: context.l10n.loginTermsLink,
                                      style: TextStyle(
                                        color: colors.body,
                                        decoration: TextDecoration.underline,
                                      ),
                                      recognizer: _tosRecognizer,
                                    ),
                                    TextSpan(text: context.l10n.loginTermsAnd),
                                    TextSpan(
                                      text: context.l10n.loginPrivacyLink,
                                      style: TextStyle(
                                        color: colors.body,
                                        decoration: TextDecoration.underline,
                                      ),
                                      recognizer: _privacyRecognizer,
                                    ),
                                    TextSpan(
                                      text: context.l10n.loginTermsSuffix,
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: QurafySpacing.space4),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AuthButton extends StatelessWidget {
  final String label;
  final bool isGoogle;
  final VoidCallback? onPressed;

  const _AuthButton({
    required this.label,
    required this.isGoogle,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final Widget content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        isGoogle
            ? Image.asset('assets/google.png', width: 22, height: 22)
            : const Icon(Icons.apple, size: 22, color: Colors.white),
        const SizedBox(width: QurafySpacing.space3),
        Text(
          label,
          style: typography.body.copyWith(
            fontWeight: FontWeight.w600,
            color: isGoogle ? colors.ink : Colors.white,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );

    // Google tetap tombol terang berbingkai; Apple pakai gradasi hitam halus.
    if (isGoogle) {
      return ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.surface,
          foregroundColor: colors.ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            side: BorderSide(color: colors.edge, width: 1.2),
          ),
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
        ),
        child: content,
      );
    }

    // Apple: gradasi hitam halus.
    //
    // Susunannya sengaja begini supaya ripple menutupi **seluruh** tombol,
    // termasuk tepi atas–bawah:
    //  • Tinggi 52 dipasang di `SizedBox` yang membungkus `Material`, jadi area
    //    ripple (dan clip membulatnya) persis setinggi tombol.
    //  • Gradasi digambar oleh `Ink` setinggi penuh, lalu `InkWell` mengisi
    //    seluruh kotak itu — splash tidak "menyusut" mengikuti teks.
    //  • Bayangan dibuat sendiri lewat `DecoratedBox` luar; `elevation: 0`
    //    supaya Material tak menambah inset yang membuat splash tak full.
    final radius = BorderRadius.circular(QurafySpacing.radiusLg);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: const BoxDecoration(gradient: kQfDarkGradient),
              child: InkWell(
                onTap: onPressed,
                splashColor: Colors.white.withValues(alpha: 0.10),
                highlightColor: Colors.white.withValues(alpha: 0.05),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
