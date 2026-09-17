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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Assalamu\'alaikum,',
          style: typography.body.copyWith(
            color: isDarkBg ? colors.ink.withAlpha(150) : colors.ink,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 2),
        BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            return Text(
              state is Authenticated ? state.user.name.split(' ')[0] : '',
              style: typography.fontVoice.copyWith(
                color: isDarkBg ? colors.ink.withAlpha(150) : colors.ink,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
      ],
    );
  }
}
