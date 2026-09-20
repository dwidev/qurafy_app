import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';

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
          // Concentric circles with route icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.edgeSoft, width: 1),
            ),
            child: Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.edgeSoft.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.accentSoft,
                    ),
                    child: Center(
                      child: Icon(
                        LucideIcons.route,
                        color: colors.accent,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4 + 4),

          // Centered greeting below icon
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Assalamu\'alaikum, ',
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
            'Mulai perjalanan\nkhatammu',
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
              'Tentukan targetmu, Qurafy susun\njadwal bacaan harian sampai selesai.',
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
            height: 48,
            child: ElevatedButton(
              onPressed: onCreatePlanPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.ink,
                foregroundColor: colors.paper,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(100),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Buat Plan Khatam',
                    style: typography.body.copyWith(
                      color: colors.paper,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(LucideIcons.arrowRight, size: 16, color: colors.paper),
                ],
              ),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Link text
          GestureDetector(
            onTap: () => context.go(AppRouter.surahPath),
            child: Text(
              'atau jelajahi surah bebas',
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
