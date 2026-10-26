import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/subscription_plan.dart';
import '../cubit/entitlement_cubit.dart';
import 'plan_benefit_row.dart';
import 'plan_price_placeholder.dart';

/// Kartu paket Pro di dalam carousel.
///
/// Design Read (`docs/design-system.md` §5 + §11):
/// - Kartu putih flat di atas `paper`, radius 20, border `edgeSoft`, shadow
///   timbul — mengikuti kartu elevated lainnya.
/// - Benefit ditampilkan sebagai list ber-divider, bukan kotak ikon (§11.1).
/// - Aksen hijau minimal: hanya chip "Paling hemat". CTA memakai `dark` (hitam).
/// - Ikon benefit `muted`, masing-masing berbeda sesuai fiturnya.
class SubscriptionPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;

  const SubscriptionPlanCard({super.key, required this.plan});

  /// Membangun kartu satu paket langganan.
  ///
  /// Susunannya dari atas ke bawah: nama paket dari server beserta penanda
  /// unggulan, harga sebagai fokus kartu (dibungkus `Wrap` agar periode turun
  /// baris sendiri di layar sempit ketimbang terpotong, dengan harga normal
  /// dicoret untuk menonjolkan penghematan tahunan), daftar fitur sebagai list
  /// ber-divider, lalu CTA hitam di dasar kartu.
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final highlighted = plan.highlighted;
    final price = planPricePlaceholder(plan);
    final strikePrice = planStrikePricePlaceholder(plan);
    final period = planPeriodLabel(plan);
    final isYearly = plan.isYearly;
    final buttonLabel = isYearly ? 'Langganan Tahunan' : 'Langganan Bulanan';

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
                if (highlighted) _HighlightChip(),
              ],
            ),
            const SizedBox(height: 14.0),

            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 6.0,
              runSpacing: 2.0,
              children: [
                Text(
                  price ?? '-',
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
                    '/ $period',
                    style: typo.body.copyWith(
                      fontSize: 13.0,
                      color: colors.muted,
                    ),
                  ),
                ),
                if (strikePrice != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3.0),
                    child: Text(
                      strikePrice,
                      style: typo.body.copyWith(
                        fontSize: 13.0,
                        color: colors.faint,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: colors.faint,
                        decorationThickness: 1.2,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6.0),

            Text(
              _savingsCopy(plan),
              style: typo.caption.copyWith(
                fontSize: 11.5,
                color: colors.faint,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              kPlanPricePlaceholderNotice,
              style: typo.caption.copyWith(fontSize: 10.5, color: colors.faint),
            ),

            const SizedBox(height: 16.0),

            PlanBenefitList(
              items: plan.featureItems,
              featureKeys: plan.features,
            ),

            const SizedBox(height: 20.0),

            QfButton(
              onPressed: () => _onSubscribeTap(context),
              variant: QfButtonVariant.dark,
              size: QfButtonSize.lg,
              expand: true,
              label: buttonLabel,
            ),
          ],
        ),
      ),
    );
  }

  String _savingsCopy(SubscriptionPlan plan) {
    if (plan.isYearly) {
      return 'Hemat Rp149.000 dibanding langganan bulanan';
    }
    return 'Hemat Rp10.000 dari harga normal · berhenti kapan saja';
  }

  /// Belum ada alur pembelian, jadi ketukan ini tidak menjual apa pun.
  ///
  /// Yang dikerjakan hanya sinkronisasi paksa: status yang diaktifkan di luar
  /// aplikasi (admin grant, pembelian lewat toko) langsung terlihat tanpa
  /// menunggu TTL cache habis.
  void _onSubscribeTap(BuildContext context) {
    context.read<EntitlementCubit>().refreshNow();
    QfSnackBar.success(
      context,
      'Pembelian akan segera tersedia. Status diperbarui.',
    );
  }
}

/// Chip "Paling hemat": aksen hijau lembut di kartu unggulan.
class _HighlightChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: BorderRadius.circular(999.0),
      ),
      child: Text(
        'Paling hemat',
        style: typo.caption.copyWith(
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          color: colors.accent,
          letterSpacing: -0.1,
        ),
      ),
    );
  }
}
