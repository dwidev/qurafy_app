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
/// - Jika user Free:
///   - [child] dibungkus `AbsorbPointer` (disable interaksi, loading tetap jalan)
///   - Layer transparan `GestureDetector` di atas menangkap tap → paywall
///   - Dengan [showBadge] badge `PRO` di sudut kanan atas; [dimmed] pudarkan
/// - Jika [isLoading] true: child dirender apa adanya, tidak di-gate.
///
/// Contoh:
/// ```dart
/// QfProFeatureWrapper(
///   featureKey: FeatureKeys.archiveExport,
///   showBadge: true,
///   isLoading: loaded?.isExporting == true,
///   child: OutlinedButton.icon(...),
/// )
/// ```
class QfProFeatureWrapper extends StatelessWidget {
  final String featureKey;
  final Widget child;
  final bool dimmed;
  final bool showBadge;
  final bool isLoading;

  const QfProFeatureWrapper({
    super.key,
    required this.featureKey,
    required this.child,
    this.dimmed = false,
    this.showBadge = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    // Loading: biarkan child handle sendiri (spinner, disabled), jangan gate
    if (isLoading) return child;

    return BlocBuilder<EntitlementCubit, EntitlementState>(
      builder: (context, state) {
        final hasAccess = state is EntitlementLoaded
            ? state.entitlement.hasFeature(featureKey)
            : state is EntitlementError
            ? state.fallback.hasFeature(featureKey)
            : false;

        if (hasAccess) return child;

        // Free user: disable child (AbsorbPointer) + tangkap tap di layer atas
        final gatedChild = dimmed ? Opacity(opacity: 0.6, child: child) : child;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Child disable interaksi tapi tetap render visual (loading dll)
            AbsorbPointer(absorbing: true, child: gatedChild),
            // 2. Layer transparan tangkap tap → paywall
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => QfPaywallBottomSheet.show(context: context),
              ),
            ),
            // 3. Badge/lock indicator
            if (showBadge)
              Positioned(
                top: -6.0,
                right: -4.0,
                child: const QfProBadge(size: 10.0),
              )
            else
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Icon(LucideIcons.lock, size: 18.0),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
