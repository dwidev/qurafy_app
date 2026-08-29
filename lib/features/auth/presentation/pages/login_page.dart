import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:qurafy_app/core/widgets/quran_marquee.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/router/app_router.dart';
import 'package:go_router/go_router.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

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

    return Scaffold(
      backgroundColor: colors.paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Top gradient overlay (not full page)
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

          // Ambient overlay to keep background text subtle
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

          // Content
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 2),

                // Centered App Brand with localized Marquee behind it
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
                            style: typography.fontVoice.copyWith(fontSize: 70),
                          ),
                          const SizedBox(height: QurafySpacing.space1),
                          Text(
                            'Rencanakan bacaanmu, sampai khatam.',
                            textAlign: TextAlign.center,
                            style: typography.fontVoice.copyWith(
                              color: colors.body.withValues(alpha: 0.8),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 6),

                // Auth Buttons at the bottom
                Padding(
                  padding: const EdgeInsets.all(QurafySpacing.space6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Divider with text before buttons
                      Row(
                        children: [
                          Expanded(
                            child: Divider(color: colors.edge, thickness: 1),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: QurafySpacing.space3,
                            ),
                            child: Text(
                              'Masuk untuk memulai',
                              style: typography.caption.copyWith(
                                color: colors.muted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(color: colors.edge, thickness: 1),
                          ),
                        ],
                      ),
                      const SizedBox(height: QurafySpacing.space4),

                      // Google Login
                      _OAuthButton(
                        onPressed: () => context.go(AppRouter.dashboardPath),
                        colors: colors,
                        typography: typography,
                        isGoogle: true,
                        label: 'Masuk dengan Google',
                      ),
                      const SizedBox(height: QurafySpacing.space3),

                      // Apple Login
                      _OAuthButton(
                        onPressed: () => context.go(AppRouter.dashboardPath),
                        colors: colors,
                        typography: typography,
                        isGoogle: false,
                        label: 'Masuk dengan Apple',
                      ),
                      const SizedBox(height: QurafySpacing.space6),

                      // Privacy Note
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 11,
                            height: 1.4,
                          ),
                          children: [
                            const TextSpan(
                              text: 'Dengan masuk, Anda menyetujui ',
                            ),
                            TextSpan(
                              text: 'Ketentuan Layanan',
                              style: const TextStyle(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                              recognizer: _tosRecognizer,
                            ),
                            const TextSpan(text: '\ndan '),
                            TextSpan(
                              text: 'Kebijakan Privasi',
                              style: const TextStyle(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                              recognizer: _privacyRecognizer,
                            ),
                            const TextSpan(text: ' Qurafy.'),
                          ],
                        ),
                      ),
                    ],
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

class _OAuthButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final QurafyColors colors;
  final QurafyTypography typography;
  final bool isGoogle;
  final String label;

  const _OAuthButton({
    required this.onPressed,
    required this.colors,
    required this.typography,
    required this.isGoogle,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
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
      child: Row(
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
