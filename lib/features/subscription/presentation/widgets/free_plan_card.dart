import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/theme.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/subscription_plan.dart';

/// Kartu paket Gratis yang selaras secara proporsi dan tipografi dengan
/// [SubscriptionPlanCard], tanpa kotak dalam bertumpuk.
class FreePlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isSelected;
  final VoidCallback? onCardTap;

  const FreePlanCard({
    super.key,
    required this.plan,
    this.isSelected = false,
    this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: QurafyTheme.motionFast,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(
          color: isSelected ? colors.edge : colors.edgeSoft,
          width: 1.0,
        ),
      ),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9.0,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        borderRadius: BorderRadius.circular(999.0),
                      ),
                      child: Text(
                        context.l10n.subFreeTierPill,
                        style: typo.caption.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: colors.muted,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16.0),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 4.0,
                  runSpacing: 2.0,
                  children: [
                    Text(
                      'Rp0',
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
                        context.l10n.subFreeForever,
                        style: typo.body.copyWith(
                          fontSize: 13.0,
                          color: colors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6.0),
                Text(
                  context.l10n.subFreeCardDesc,
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                    height: 1.35,
                  ),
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
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < plan.featureItems.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12.0),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Icon(
                                LucideIcons.check,
                                size: 15.0,
                                color: colors.muted,
                              ),
                            ),
                            const SizedBox(width: 11.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    plan.featureItems[i].title,
                                    style: typo.body.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: colors.ink,
                                      height: 1.3,
                                    ),
                                  ),
                                  if (plan.featureItems[i].subtitle !=
                                      null) ...[
                                    const SizedBox(height: 2.0),
                                    Text(
                                      plan.featureItems[i].subtitle!,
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
                  ),
                ],
                const SizedBox(height: 22.0),
                Container(
                  height: 48.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(12.0),
                    border: Border.all(color: colors.edge, width: 1.0),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.check, size: 15.0, color: colors.muted),
                      const SizedBox(width: 6.0),
                      Flexible(
                        child: Text(
                          context.l10n.subCurrentActivePlanButton,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typo.label.copyWith(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            color: colors.muted,
                          ),
                        ),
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
  }
}
