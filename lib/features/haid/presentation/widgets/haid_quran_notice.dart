import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../bloc/haid_cubit.dart';

/// Menampilkan pemberitahuan lembut setiap kali pengguna membuka reader selama
/// periode haid aktif.
///
/// Tidak memblokir bacaan; preferensi `haidQuranNotice` mematikannya, tracker
/// haid yang nonaktif juga menahan pemberitahuan, dan pemanggilan di luar
/// shell ber-provider (mis. test komponen) diabaikan dengan aman.
void maybeShowHaidQuranNotice(BuildContext context, {HaidCubit? cubit}) {
  HaidCubit resolved;
  try {
    resolved = cubit ?? context.read<HaidCubit>();
  } catch (_) {
    return;
  }
  if (!resolved.state.shouldShowQuranNotice) return;
  QfMiniToast.show(
    context,
    context.l10n.haidQuranNoticeBody,
    icon: LucideIcons.moon,
    bottomOffset: 96.0,
  );
}
