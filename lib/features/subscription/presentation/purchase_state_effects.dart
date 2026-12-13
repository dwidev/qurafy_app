import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_identity.dart';
import '../../../core/extensions/context_extension.dart';
import '../../../core/widgets/qf_native_confirm_dialog.dart';
import '../../../core/widgets/qf_snack_bar.dart';
import 'cubit/entitlement_cubit.dart';
import 'cubit/purchase_state.dart';

/// Efek UI satu [PurchaseState] untuk halaman yang memulai pembelian.
///
/// Dipakai bersama oleh halaman paket dan halaman promo supaya hasil
/// pembelian (snackbar, entitlement) tidak punya dua salinan aturan.
/// Presentasi lencana milik `PurchaseReconciler` (lewat listener akar), jadi
/// helper ini tidak pernah mem-publish kode dari [PurchaseState] lagi.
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
    case PurchaseStatus.alreadyOwned:
      break;
  }
}

/// Dialog "sudah berlangganan" + aksi membuka pengelolaan di Play.
///
/// Dipakai halaman paket dan promo supaya tidak menabrak dialog mentah Play
/// ("already subscribed") saat akun Play aktif sudah memiliki produk.
Future<void> showAlreadyOwnedSubscriptionDialog(
  BuildContext context,
  String? productId,
) async {
  final manage = await QfNativeConfirmDialog.show(
    context: context,
    title: context.l10n.subManageTitle,
    message: context.l10n.subAlreadyOwnedMessage,
    confirmLabel: context.l10n.subManageInPlayTitle,
    cancelLabel: context.l10n.commonClose,
  );
  if (manage != true || productId == null || !context.mounted) return;

  final uri = Uri.parse(
    'https://play.google.com/store/account/subscriptions'
    '?sku=$productId&package=${AppIdentity.bundleId}',
  );
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // Jatuh ke pesan di bawah.
  }
  if (context.mounted) QfSnackBar.error(context, context.l10n.errorGeneric);
}
