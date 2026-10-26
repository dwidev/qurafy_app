import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/subscription_plan.dart';
import 'plan_benefit_row.dart';

/// Kartu paket Gratis di dalam carousel.
///
/// Seluruh teks — nama paket dan daftar fitur — berasal dari
/// `GET /api/v1/subscriptions/plans` (§9.1.3).
///
/// Gaya kartu sama dengan kartu Pro (surface, radius 20, border `edgeSoft`,
/// shadow halus) agar seimbang di dalam carousel. Di dasarnya terdapat status
/// bar netral (bukan tombol beli) setinggi tombol CTA kartu Pro.
class FreePlanCard extends StatelessWidget {
  final SubscriptionPlan plan;

  const FreePlanCard({super.key, required this.plan});

  /// Membangun kartu paket Gratis.
  ///
  /// Susunannya mengikuti kartu paket berbayar supaya keduanya terbaca sebagai
  /// satu keluarga: header nama paket dengan penanda paket dasar, harga Rp0
  /// tanpa periode, daftar fitur sebagai list ber-divider, lalu status bar
  /// penanda paket aktif setinggi `QfButtonSize.lg` — tinggi yang sama dengan
  /// CTA di kartu berbayar, agar dasar kedua kartu sejajar.
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return DecoratedBox(
      decoration: planCardDecoration(context),
      child: Padding(
        padding: kPlanCardPadding,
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
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                      color: colors.muted,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 3.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(999.0),
                  ),
                  child: Text(
                    'Dasar',
                    style: typo.caption.copyWith(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w700,
                      color: colors.muted,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14.0),

            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 6.0,
              runSpacing: 2.0,
              children: [
                Text(
                  'Rp0',
                  style: typo.heading.copyWith(
                    fontSize: 30.0,
                    fontWeight: FontWeight.w800,
                    color: colors.ink,
                    letterSpacing: -1.0,
                    height: 1.0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3.0),
                  child: Text(
                    '/ selamanya',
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
              'Akses dasar ibadah harian tanpa biaya',
              style: typo.caption.copyWith(
                fontSize: 11.5,
                color: colors.faint,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16.0),

            PlanBenefitList(
              items: plan.featureItems,
              featureKeys: plan.features,
            ),

            const SizedBox(height: 20.0),

            Container(
              height: 48.0,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.check, size: 15.0, color: colors.muted),
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      'Paket Aktif Saat Ini',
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
    );
  }
}
