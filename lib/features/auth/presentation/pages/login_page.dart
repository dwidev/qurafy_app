import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_env.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/monitoring/alice_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/quran_marquee.dart';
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Membuka Ketentuan Layanan...')),
        );
      };
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Membuka Kebijakan Privasi...')),
        );
      };
  }

  @override
  void dispose() {
    _tosRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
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

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Authenticated) {
          context.go(AppRouter.dashboardPath);
        } else if (state is AuthFailureState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: colors.ink),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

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
                        colors.accent.withValues(alpha: isDark ? 0.25 : 0.15),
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
                    // Top Bar with Alice Debug Inspector Button (UAT/Dev Only)
                    if (!AppEnv.isProd)
                      Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: IconButton(
                            icon: Icon(
                              LucideIcons.bug,
                              color: colors.muted,
                              size: 20,
                            ),
                            tooltip: 'Alice HTTP Inspector',
                            onPressed: () {
                              if (getIt.isRegistered<AliceService>()) {
                                getIt<AliceService>().showInspector();
                              }
                            },
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 16),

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
                                'Rencanakan bacaanmu, sampai khatam.',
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
                            label: 'Lanjutkan dengan Google',
                            isGoogle: true,
                            isLoading: isLoading,
                            onPressed: isLoading
                                ? null
                                : () {
                                    context.read<AuthBloc>().add(
                                      const AuthGoogleSignInRequested(),
                                    );
                                  },
                          ),
                          const SizedBox(height: QurafySpacing.space3),
                          _AuthButton(
                            label: 'Lanjutkan dengan Apple',
                            isGoogle: false,
                            isLoading: false,
                            onPressed: isLoading
                                ? null
                                : () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Apple Sign In segera hadir',
                                        ),
                                      ),
                                    );
                                  },
                          ),
                          const SizedBox(height: QurafySpacing.space6),
                          Text.rich(
                            TextSpan(
                              text: 'Dengan melanjutkan, kamu menyetujui ',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Ketentuan Layanan',
                                  style: TextStyle(
                                    color: colors.body,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: _tosRecognizer,
                                ),
                                const TextSpan(text: ' dan '),
                                TextSpan(
                                  text: 'Kebijakan Privasi',
                                  style: TextStyle(
                                    color: colors.body,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: _privacyRecognizer,
                                ),
                                const TextSpan(text: ' kami.'),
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
    );
  }
}

class _AuthButton extends StatelessWidget {
  final String label;
  final bool isGoogle;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _AuthButton({
    required this.label,
    required this.isGoogle,
    this.isLoading = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final Color bg;
    final BorderSide border;
    final Color textColor;
    final Widget icon;

    if (isGoogle) {
      bg = colors.surface;
      border = BorderSide(color: colors.edge, width: 1.2);
      textColor = colors.ink;
      icon = Image.asset('assets/google.png', width: 22, height: 22);
    } else {
      bg = const Color(0xFF000000);
      border = BorderSide.none;
      textColor = Colors.white;
      icon = const Icon(Icons.apple, size: 22, color: Colors.white);
    }

    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: textColor,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
          side: border,
        ),
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      ),
      child: isLoading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: textColor,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                icon,
                const SizedBox(width: QurafySpacing.space3),
                Text(
                  label,
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: textColor,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
    );
  }
}
