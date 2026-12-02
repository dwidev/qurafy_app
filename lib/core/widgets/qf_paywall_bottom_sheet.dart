import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../design_system/spacing.dart';
import '../design_system/theme.dart';
import '../extensions/context_extension.dart';
import '../router/app_router.dart';
import 'buttons/qf_button.dart';
import 'qf_pro_badge.dart';

/// Pintu pemanggil paywall terpadu Qurafy Pro.
///
/// Ketika dipanggil lewat [QfPaywallBottomSheet.show] di dalam aplikasi ber-router,
/// langsung meluncurkan dark sheet `AppRouter.subscriptionPlansPath` yang memuat
/// foto pembaca beserta slider pilihan paket (`Tahunan`, `Bulanan`, `Gratis`)
/// sehingga pengguna tidak melewati dua langkah berbeda.
class QfPaywallBottomSheet extends StatelessWidget {
  const QfPaywallBottomSheet({super.key});

  static Future<void> show({required BuildContext context}) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      return AppRouter.router.push<void>(AppRouter.subscriptionPlansPath);
    }
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QfPaywallBottomSheet(),
    );
  }

  void _openPlans(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    Navigator.of(context).maybePop();
    router?.push(AppRouter.subscriptionPlansPath);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: QurafyTheme.dark,
      child: Builder(
        builder: (darkContext) {
          final colors = darkContext.colors;
          final typo = darkContext.typography;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: colors.paper,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28.0),
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.12),
                  width: 1.0,
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28.0),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: QurafySpacing.space6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 236.0,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/hero-showing-mobile.jpg',
                              fit: BoxFit.cover,
                              alignment: const Alignment(0.0, -0.82),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    colors.paper.withValues(alpha: 0.22),
                                    Colors.transparent,
                                    colors.paper.withValues(alpha: 0.90),
                                    colors.paper,
                                  ],
                                  stops: const [0.0, 0.34, 0.72, 0.90],
                                ),
                              ),
                            ),
                            Positioned(
                              top: 10.0,
                              left: 0.0,
                              right: 0.0,
                              child: Center(
                                child: Container(
                                  width: 36.0,
                                  height: 4.0,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.30),
                                    borderRadius: BorderRadius.circular(999.0),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 6.0,
                              right: 8.0,
                              child: IconButton(
                                onPressed: () =>
                                    Navigator.of(darkContext).maybePop(),
                                icon: Icon(
                                  LucideIcons.x,
                                  size: 18.0,
                                  color: colors.body,
                                ),
                                tooltip: 'Tutup',
                              ),
                            ),
                            Positioned(
                              left: QurafySpacing.space5,
                              right: QurafySpacing.space5,
                              bottom: 0.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  QfQurafyProWordmark(
                                    fontSize: 15.0,
                                    textColor: colors.ink,
                                    badgeSize: 9.0,
                                  ),
                                  const SizedBox(height: 8.0),
                                  Text(
                                    'Ritme khatam lebih tenang & terjaga',
                                    style: typo.heading.copyWith(
                                      fontSize: 20.5,
                                      fontWeight: FontWeight.w700,
                                      color: colors.ink,
                                      height: 1.22,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          QurafySpacing.space5,
                          QurafySpacing.space3,
                          QurafySpacing.space5,
                          0.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Buka analitik penuh, pemulihan jadwal tanpa batas, dan kustomisasi berbagi ayat.',
                              style: typo.body.copyWith(
                                fontSize: 13.0,
                                color: colors.muted,
                                height: 1.48,
                              ),
                            ),
                            const SizedBox(height: QurafySpacing.space5),
                            QfButton(
                              label: 'Lihat Pilihan Paket',
                              onPressed: () => _openPlans(darkContext),
                              variant: QfButtonVariant.light,
                              size: QfButtonSize.lg,
                              expand: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
