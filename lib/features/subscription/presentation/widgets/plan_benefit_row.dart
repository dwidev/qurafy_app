import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/subscription_plan.dart';
import 'plan_feature_icons.dart';

/// Satu baris fitur di daftar benefit paket: ikon line tipis, judul, subjudul.
///
/// Mengikuti pola benefit paywall §11.2 (`_BenefitRow`): ikon `muted` 18sp
/// tanpa kotak — benefit adalah list jujur, bukan mosaic icon grid.
class PlanBenefitRow extends StatelessWidget {
  final PlanFeatureItem item;

  /// Feature key paket, dipakai lebih dulu saat menentukan ikon.
  final List<String> featureKeys;

  /// `true` bila baris dirender di atas permukaan gelap (kartu Pro gradasi):
  /// ikon & teks memakai warna terang agar tetap terbaca.
  final bool inverted;

  const PlanBenefitRow({
    super.key,
    required this.item,
    this.featureKeys = const [],
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final iconColor = inverted ? colors.body : colors.muted;
    final titleColor = inverted ? Colors.white : colors.ink;
    final subtitleColor = inverted ? colors.muted : colors.muted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PlanFeatureIcons.forItem(item, featureKeys: featureKeys),
            size: 17.0,
            color: iconColor,
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: typo.label.copyWith(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                    height: 1.3,
                  ),
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 2.0),
                  Text(
                    item.subtitle!,
                    style: typo.caption.copyWith(
                      fontSize: 11.5,
                      color: subtitleColor,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar fitur sebagai list ber-divider dalam satu container ber-border.
///
/// Sesuai §11.1 "list not cards": border tipis `edgeSoft`, radius 16, tiap
/// baris dipisah divider halus — bukan kartu-kartu kecil terpisah.
class PlanBenefitList extends StatelessWidget {
  final List<PlanFeatureItem> items;
  final List<String> featureKeys;

  /// `true` bila list dirender di atas permukaan gelap: border & divider
  /// memakai putih semi-transparan agar tak tenggelam.
  final bool inverted;

  const PlanBenefitList({
    super.key,
    required this.items,
    this.featureKeys = const [],
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (items.isEmpty) return const SizedBox.shrink();

    final border = inverted
        ? Colors.white.withValues(alpha: 0.12)
        : colors.edgeSoft;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: border, width: 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1.0, color: border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: PlanBenefitRow(
                item: items[i],
                featureKeys: featureKeys,
                inverted: inverted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shadow kartu katalog — lebih timbul dari kartu datar lain supaya kartu
/// terasa "mengambang" di atas `paper`, namun tetap lembut dan elegan:
/// `black 0.08 / blur 12 / (0,4)`.
const List<BoxShadow> kPlanCardShadow = [
  BoxShadow(
    color: Color(0x14000000), // black ~0.08
    blurRadius: 12.0,
    offset: Offset(0, 4),
  ),
];

/// Radius kartu katalog. 20 mengikuti §5 (elevated card 16–20).
const double kPlanCardRadius = 20.0;

/// Dekorasi bersama kartu katalog: surface putih, radius, shadow halus.
///
/// Tanpa border — shadow yang lebih timbul sudah cukup memisahkan kartu dari
/// `paper`, sehingga kartu tampak bersih dan elegan.
BoxDecoration planCardDecoration(BuildContext context) {
  final colors = context.colors;

  return BoxDecoration(
    color: colors.surface,
    borderRadius: BorderRadius.circular(kPlanCardRadius),
    boxShadow: kPlanCardShadow,
  );
}

/// Padding dalam kartu katalog.
const EdgeInsets kPlanCardPadding = EdgeInsets.symmetric(
  horizontal: 20.0,
  vertical: 20.0,
);
