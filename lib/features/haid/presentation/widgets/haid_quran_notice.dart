import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_mini_toast.dart';
import '../../domain/haid_preview_store.dart';

/// Menampilkan pemberitahuan lembut sekali per siklus haid saat pengguna
/// membuka reader. Tidak memblokir bacaan; preferensi `haidQuranNotice`
/// mematikannya, dan tracker haid yang nonaktif juga menahan pemberitahuan.
void maybeShowHaidQuranNotice(BuildContext context) {
  final store = HaidPreviewStore.instance;
  if (!store.shouldShowQuranNotice) return;
  store.markQuranNoticeShown();
  QfMiniToast.show(
    context,
    context.l10n.haidQuranNoticeBody,
    icon: LucideIcons.moon,
    bottomOffset: 96.0,
  );
}
