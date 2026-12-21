import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/ramadan_brand.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../state/ramadan_ui_controller.dart';

/// Tampilan status reusable untuk kondisi memuat, kosong, dan galat pada
/// layar-layar Mode Ramadan agar tetap tenang dan bebas overflow di 320dp.
class RamadanStatusView extends StatelessWidget {
  final RamadanViewStatus status;
  final VoidCallback? onRetry;
  final String? actionLabel;

  const RamadanStatusView({
    super.key,
    required this.status,
    this.onRetry,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    if (status == RamadanViewStatus.loading) {
      return Center(
        child: Padding(
          padding: QurafySpacing.all6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28.0,
                height: 28.0,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.accent,
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                l10n.ramadanStatusLoading,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(
                  fontSize: 14.0,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isError = status == RamadanViewStatus.error;

    return Center(
      child: Padding(
        padding: QurafySpacing.all6,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isError)
              Icon(LucideIcons.cloudOff, size: 32.0, color: colors.muted)
            else
              const RamadanBrandMark(size: 28.0),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              isError
                  ? l10n.ramadanStatusErrorTitle
                  : l10n.ramadanStatusEmptyTitle,
              textAlign: TextAlign.center,
              style: typography.heading.copyWith(
                fontSize: 17.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              isError
                  ? l10n.ramadanStatusErrorBody
                  : l10n.ramadanStatusEmptyBody,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                fontSize: 14.0,
                color: colors.muted,
                height: 1.45,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: QurafySpacing.space5),
              QfButton(
                onPressed: onRetry,
                variant: QfButtonVariant.primary,
                size: QfButtonSize.md,
                icon: isError ? LucideIcons.rotateCcw : LucideIcons.bookOpen,
                label: actionLabel ?? l10n.ramadanStatusRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
