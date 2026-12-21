import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/error_category.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_error_view.dart';
import '../bloc/qibla_bloc.dart';
import '../bloc/qibla_event.dart';
import '../bloc/qibla_state.dart';
import '../widgets/qibla_compass_dial.dart';

/// Layar arah kiblat: bearing dihitung dari koordinat GPS pengguna, dial
/// mengikuti sensor kompas perangkat.
class QiblaPage extends StatelessWidget {
  const QiblaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<QiblaBloc>(
      create: (_) => getIt<QiblaBloc>()..add(const QiblaStarted()),
      child: const _QiblaView(),
    );
  }
}

class _QiblaView extends StatelessWidget {
  const _QiblaView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.l10n.qiblaTitle,
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
            fontSize: 18.0,
          ),
        ),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: BlocBuilder<QiblaBloc, QiblaState>(
          builder: (context, state) {
            return switch (state) {
              QiblaLoaded() => _LoadedView(state: state),
              QiblaError() => _ErrorView(error: state),
              _ => const _LoadingView(),
            };
          },
        ),
      ),
    );
  }
}

class _LoadedView extends StatelessWidget {
  final QiblaLoaded state;

  const _LoadedView({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final heading = state.heading;
    final aligned = state.isAligned;
    final turn = heading == null ? 0.0 : state.direction.turnFrom(heading);
    final degrees = turn.abs().round();
    final hint = aligned
        ? l10n.qiblaAligned
        : turn.isNegative
        ? l10n.qiblaTurnLeft(degrees)
        : l10n.qiblaTurnRight(degrees);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      children: [
        const Spacer(),
        if (heading == null)
          const _LoadingView()
        else ...[
          QiblaCompassDial(direction: state.direction, heading: heading),
          const SizedBox(height: QurafySpacing.space5),
          AnimatedDefaultTextStyle(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            style: typography.body.copyWith(
              color: aligned ? colors.accent : colors.muted,
              fontSize: 13.0,
              fontWeight: aligned ? FontWeight.w500 : FontWeight.w400,
            ),
            child: Text(hint, textAlign: TextAlign.center),
          ),
        ],
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space6,
            0,
            QurafySpacing.space6,
            QurafySpacing.space5,
          ),
          child: Column(
            children: [
              _MetaRow(
                label: l10n.qiblaLocationLabel,
                value: state.direction.locationName,
              ),
              const SizedBox(height: QurafySpacing.space3),
              _MetaRow(
                label: l10n.qiblaAngleLabel,
                value: l10n.qiblaAngleFromNorth(
                  state.direction.bearing.toStringAsFixed(2),
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                l10n.qiblaCalibrationHint,
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22.0,
            height: 22.0,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: colors.accent,
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),
          Text(
            context.l10n.qiblaCalculating,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final QiblaError error;

  const _ErrorView({required this.error});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    // Kegagalan yang tidak punya penjelasan sendiri memakai tampilan galat
    // standar, bukan pesan umum yang ditempel di tengah layar.
    if (error.kind == QiblaErrorKind.custom) {
      return QfErrorView(
        category: ErrorCategory.system,
        onRetry: () => context.read<QiblaBloc>().add(const QiblaStarted()),
      );
    }

    final message = switch (error.kind) {
      QiblaErrorKind.sensorTimeout => l10n.qiblaSensorTimeout,
      QiblaErrorKind.sensorUnavailable => l10n.qiblaSensorUnavailable,
      QiblaErrorKind.locationUnavailable => l10n.qiblaLocationUnavailable,
      QiblaErrorKind.custom => l10n.errorGeneric,
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.compass, size: 32.0, color: colors.muted),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.body,
                fontSize: 13.0,
                height: 1.5,
              ),
            ),
            const SizedBox(height: QurafySpacing.space5),
            QfButton(
              label: l10n.commonRetry,
              variant: QfButtonVariant.secondary,
              onPressed: () =>
                  context.read<QiblaBloc>().add(const QiblaStarted()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris informasi tanpa kartu: label tenang di kiri, nilai di kanan.
class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 12.5,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: typography.caption.copyWith(
              color: colors.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
