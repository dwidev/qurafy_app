import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/subscription/presentation/cubit/entitlement_cubit.dart';
import '../../features/subscription/presentation/cubit/entitlement_state.dart';
import 'qf_paywall_bottom_sheet.dart';
import 'qf_pro_badge.dart';

/// Membungkus widget aksi yang membutuhkan fitur Pro tertentu.
///
/// - Jika user Pro (`hasFeature(featureKey) == true`): render [child] normal.
/// - Jika user Free: render [child] normal tapi tap apa pun memicu
///   `QfPaywallBottomSheet`. Dengan [dimmed] child dibuat pudar dan ikon
///   gembok + [QfProBadge] ditampilkan di trailing/overlay.
///
/// Contoh:
/// ```dart
/// QfProFeatureWrapper(
///   featureKey: FeatureKeys.archiveExport,
///   featureName: 'Ekspor Arsip CSV',
///   child: OutlinedButton.icon(...),
/// )
/// ```
class QfProFeatureWrapper extends StatelessWidget {
  final String featureKey;
  final String? featureName;
  final String? description;
  final Widget child;
  final bool dimmed;
  final bool showBadge;

  const QfProFeatureWrapper({
    super.key,
    required this.featureKey,
    required this.child,
    this.featureName,
    this.description,
    this.dimmed = false,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<EntitlementCubit, EntitlementState>(
      builder: (context, state) {
        final hasAccess = state is EntitlementLoaded
            ? state.entitlement.hasFeature(featureKey)
            : state is EntitlementError
            ? state.fallback.hasFeature(featureKey)
            : false;

        if (hasAccess) return child;

        final gated = dimmed ? Opacity(opacity: 0.6, child: child) : child;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => QfPaywallBottomSheet.show(
            context: context,
            featureName: featureName,
            description: description,
          ),
          child: showBadge
              ? Stack(
                  children: [
                    gated,
                    const Positioned(
                      top: 4,
                      right: 4,
                      child: QfProBadge(size: 10.0),
                    ),
                  ],
                )
              : Stack(
                  children: [
                    gated,
                    const Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(right: 12.0),
                          child: Icon(LucideIcons.lock, size: 18.0),
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
