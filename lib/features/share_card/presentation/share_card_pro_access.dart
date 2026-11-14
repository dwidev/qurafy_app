import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/feature_keys.dart';
import '../../subscription/presentation/cubit/entitlement_cubit.dart';
import '../../subscription/presentation/cubit/entitlement_state.dart';

/// Status Pro untuk kartu bagikan, dibaca dari entitlement server.
///
/// [watch] dipakai di `build` supaya daftar gaya langsung terbuka setelah
/// pembelian selesai; [read] dipakai di handler (tap/buka sheet).
abstract final class ShareCardProAccess {
  static bool watch(BuildContext context) => context
      .watch<EntitlementCubit>()
      .state
      .hasFeature(FeatureKeys.shareCardStyles);

  static bool read(BuildContext context) => context
      .read<EntitlementCubit>()
      .state
      .hasFeature(FeatureKeys.shareCardStyles);
}
