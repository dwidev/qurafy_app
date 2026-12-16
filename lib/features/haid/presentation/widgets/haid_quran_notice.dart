import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../bloc/haid_cubit.dart';

/// Menampilkan pemberitahuan lembut sekali per siklus haid saat pengguna
/// membuka reader. Tidak memblokir bacaan; preferensi `haidQuranNotice`
/// mematikannya, dan tracker haid yang nonaktif juga menahan pemberitahuan.
void maybeShowHaidQuranNotice(BuildContext context, {HaidCubit? cubit}) {
  final resolved =
      cubit ?? (getIt.isRegistered<HaidCubit>() ? getIt<HaidCubit>() : null);
  if (resolved == null) return;
  if (!resolved.state.shouldShowQuranNotice) return;
  resolved.markQuranNoticeShown();
  QfMiniToast.show(
    context,
    context.l10n.haidQuranNoticeBody,
    icon: LucideIcons.moon,
    bottomOffset: 96.0,
  );
}
