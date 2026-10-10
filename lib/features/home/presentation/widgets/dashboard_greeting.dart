import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

class DashboardGreeting extends StatelessWidget {
  final bool isDarkBg;

  const DashboardGreeting({super.key, required this.isDarkBg});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final greetingColor = isDarkBg
        ? Colors.white.withValues(alpha: 0.75)
        : colors.muted;
    final nameColor = isDarkBg ? Colors.white : colors.ink;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Assalamu\'alaikum,',
          style: typography.body.copyWith(
            color: greetingColor,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final name = state is Authenticated
                ? state.user.name.split(' ')[0]
                : '';
            return Text(
              name.isNotEmpty ? name : 'Sahabat',
              style: typography.fontVoice.copyWith(
                color: nameColor,
                fontSize: 28.0,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.4,
              ),
            );
          },
        ),
      ],
    );
  }
}
