import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/subscription_plan.dart';
import '../cubit/entitlement_cubit.dart';
import 'plan_price_placeholder.dart';

/// Kartu paket Pro bergaya editorial bersih tanpa kotak bertumpuk:
/// kartu aktif memakai permukaan gradasi gelap halus dan tombol putih tegas
/// (`QfButtonVariant.light`), sedangkan kartu samping meredup tenang dengan
/// tombol sekunder netral.
class SubscriptionPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isSelected;
  final VoidCallback? onCardTap;

  const SubscriptionPlanCard({
    super.key,
    required this.plan,
    this.isSelected = true,
    this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final l10n = context.l10n;
    final highlighted = plan.highlighted;
    final price = planPricePlaceholder(plan);
    final strikePrice = planStrikePricePlaceholder(plan);
    final period = localizedPlanPeriodLabel(context, plan);
    final isYearly = plan.isYearly;
    final buttonLabel = isYearly
        ? l10n.subStartYearlyCta
        : l10n.subStartMonthlyCta;

    final borderColor = isSelected
        ? (isDark ? Colors.white.withValues(alpha: 0.22) : colors.ink)
        : colors.edgeSoft;

    final decoration = BoxDecoration(
      color: isDark && isSelected ? null : colors.surface,
      gradient: isDark && isSelected
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
            )
          : null,
      borderRadius: BorderRadius.circular(22.0),
      border: Border.all(color: borderColor, width: isSelected ? 1.2 : 1.0),
    );

    final ctaVariant = isDark
        ? (isSelected ? QfButtonVariant.light : QfButtonVariant.secondary)
        : (isSelected ? QfButtonVariant.dark : QfButtonVariant.secondary);

    return AnimatedContainer(
      duration: QurafyTheme.motionFast,
      curve: Curves.easeOut,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onCardTap,
          borderRadius: BorderRadius.circular(22.0),
          child: Padding(
            padding: const EdgeInsets.all(22.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        plan.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typo.label.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.15,
                          color: isSelected ? colors.ink : colors.muted,
                        ),
                      ),
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 8.0),
                      _MinimalSavingsBadge(emphasized: isSelected),
                    ],
                  ],
                ),
                const SizedBox(height: 16.0),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 4.0,
                  runSpacing: 2.0,
                  children: [
                    Text(
                      price ?? '-',
                      style: typo.heading.copyWith(
                        fontSize: 28.0,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        letterSpacing: -0.9,
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2.5),
                      child: Text(
                        '/$period',
                        style: typo.body.copyWith(
                          fontSize: 13.0,
                          color: colors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6.0),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 2.0,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (strikePrice != null)
                      Text(
                        strikePrice,
                        style: typo.caption.copyWith(
                          fontSize: 12.0,
                          color: colors.faint,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: colors.faint,
                        ),
                      ),
                    Text(
                      isYearly ? l10n.subSave43 : l10n.subBillingMonthlyFlex,
                      style: typo.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.muted,
                      ),
                    ),
                    Text(
                      '·',
                      style: typo.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.faint,
                      ),
                    ),
                    Text(
                      l10n.subPriceNotice,
                      style: typo.caption.copyWith(
                        fontSize: 11.5,
                        color: colors.faint,
                      ),
                    ),
                  ],
                ),
                if (plan.featureItems.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18.0),
                    child: Divider(
                      height: 1.0,
                      thickness: 1.0,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : colors.edgeSoft,
                    ),
                  ),
                  _CleanFeatureColumn(
                    items: plan.featureItems,
                    checkHighlighted: isSelected,
                  ),
                ],
                const SizedBox(height: 22.0),
                QfButton(
                  onPressed: () => _onSubscribeTap(context),
                  variant: ctaVariant,
                  size: QfButtonSize.lg,
                  expand: true,
                  label: buttonLabel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onSubscribeTap(BuildContext context) {
    context.read<EntitlementCubit>().refreshNow(
      language: context.read<LocaleCubit>().state.code,
    );
    QfSnackBar.success(
      context,
      context.l10n.subPlanPurchaseSoon(plan.displayName),
    );
  }
}

/// Daftar fitur bersih langsung di atas permukaan kartu tanpa bingkai dalam tambahan.
class _CleanFeatureColumn extends StatelessWidget {
  final List<PlanFeatureItem> items;
  final bool checkHighlighted;

  const _CleanFeatureColumn({
    required this.items,
    required this.checkHighlighted,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12.0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Icon(
                  LucideIcons.check,
                  size: 15.0,
                  color: checkHighlighted ? colors.accent : colors.muted,
                ),
              ),
              const SizedBox(width: 11.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      items[i].title,
                      style: typo.body.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: colors.ink,
                        height: 1.3,
                      ),
                    ),
                    if (items[i].subtitle != null) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        items[i].subtitle!,
                        style: typo.caption.copyWith(
                          fontSize: 12.0,
                          color: colors.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Pil penanda "Paling hemat" minimalis tanpa efek neon berlebihan.
class _MinimalSavingsBadge extends StatelessWidget {
  final bool emphasized;

  const _MinimalSavingsBadge({required this.emphasized});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.5),
      decoration: BoxDecoration(
        color: emphasized ? colors.accentSoft : colors.edgeSoft,
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: Text(
        context.l10n.subBestSavingsPill,
        style: typo.caption.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: emphasized ? colors.accent : colors.muted,
          height: 1.1,
        ),
      ),
    );
  }
}
