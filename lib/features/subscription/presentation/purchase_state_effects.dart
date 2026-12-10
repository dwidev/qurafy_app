import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/context_extension.dart';
import '../../../core/widgets/qf_snack_bar.dart';
import 'cubit/entitlement_cubit.dart';
import 'cubit/purchase_state.dart';

/// Efek UI satu [PurchaseState] untuk halaman yang memulai pembelian.
///
/// Dipakai bersama oleh halaman paket dan halaman promo supaya hasil
/// pembelian (snackbar, entitlement, lencana) tidak punya dua salinan aturan.
/// Overlay lencana tetap milik `EntitlementTrophyListener` di akar aplikasi;
/// helper ini hanya menitipkan kode lalu menunggu overlay selesai.
Future<void> handlePurchaseStateEffects(
  BuildContext context,
  PurchaseState state,
) async {
  final l10n = context.l10n;
  switch (state.status) {
    case PurchaseStatus.success:
      final entitlementCubit = context.read<EntitlementCubit>();
      final entitlement = state.entitlement;
      if (entitlement != null) {
        await entitlementCubit.applyVerifiedEntitlement(entitlement);
      }
      if (context.mounted) QfSnackBar.success(context, l10n.subSyncSuccess);
      await entitlementCubit.publishNewlyUnlockedAndWait(
        state.newlyUnlocked,
      );
    case PurchaseStatus.pending:
      QfSnackBar.show(context, l10n.subPurchasePending);
    case PurchaseStatus.canceled:
      QfSnackBar.show(context, l10n.subPurchaseCanceled);
    case PurchaseStatus.error:
      QfSnackBar.error(
        context,
        state.message.isEmpty ? l10n.errorGeneric : state.message,
      );
    case PurchaseStatus.idle:
    case PurchaseStatus.loading:
    case PurchaseStatus.purchasing:
    case PurchaseStatus.verifying:
    case PurchaseStatus.restoredNothing:
      break;
  }
}
