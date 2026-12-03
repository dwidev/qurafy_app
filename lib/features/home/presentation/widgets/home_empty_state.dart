import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class HomeEmptyState extends StatelessWidget {
  final VoidCallback? onCreatePlanPressed;

  const HomeEmptyState({super.key, this.onCreatePlanPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: QurafySpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: QurafySpacing.space4),
          Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            textAlign: TextAlign.center,
            style: typography.arabic.copyWith(
              color: colors.accent,
              fontSize: 22.0,
              height: 1.8,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),

          // Sapaan pengguna, tepat di bawah ayat pembuka.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                context.l10n.homeGreetingAssalamualaikumWithSpace,
                style: typography.body.copyWith(
                  color: colors.muted,
                  fontSize: 14.5,
                ),
              ),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  return Text(
                    state is Authenticated ? state.user.name : '',
                    style: typography.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Title Lora
          Text(
            context.l10n.homeEmptyTitle,
            style: typography.fontVoice.copyWith(
              color: colors.ink,
              fontSize: 28.0,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space3),

          // Subtitle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              context.l10n.homeEmptySubtitle,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: QurafySpacing.space6),

          // Button
          SizedBox(
            width: 220,
            child: QfButton(
              onPressed: onCreatePlanPressed,
              variant: QfButtonVariant.dark,
              size: QfButtonSize.lg,
              label: context.l10n.homeCreatePlanCta,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Link text
          GestureDetector(
            onTap: () => context.go(AppRouter.surahPath),
            child: Text(
              context.l10n.homeOrExploreSurah,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
