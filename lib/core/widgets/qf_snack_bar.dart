import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../extensions/context_extension.dart';
import 'qf_mini_toast.dart';

/// Jenis status untuk [QfSnackBar]. Menentukan ikon dan aksen toast.
enum QfSnackBarType { info, success, error, warning }

/// Alias lama untuk [QfMiniToast]. Semua pesan status sekarang tampil sebagai
/// toast mini di bawah layar, bukan banner penuh dari atas.
///
/// ```dart
/// QfSnackBar.show(context, 'Grup dihapus permanen.');
/// QfSnackBar.success(context, 'Tersimpan.');
/// QfSnackBar.error(context, 'Gagal memuat.');
/// QfSnackBar.warning(context, 'Perhatian.');
/// ```
class QfSnackBar {
  QfSnackBar._();

  static void show(
    BuildContext context,
    String message, {
    QfSnackBarType type = QfSnackBarType.info,
    IconData? icon,
  }) {
    QfMiniToast.show(
      context,
      message,
      icon: icon ?? _icon(type),
      accent: type == QfSnackBarType.success,
      iconColor: type == QfSnackBarType.error ? context.colors.danger : null,
    );
  }

  static void success(BuildContext context, String message, {IconData? icon}) =>
      show(context, message, type: QfSnackBarType.success, icon: icon);

  static void error(BuildContext context, String message, {IconData? icon}) =>
      show(context, message, type: QfSnackBarType.error, icon: icon);

  static void warning(BuildContext context, String message, {IconData? icon}) =>
      show(context, message, type: QfSnackBarType.warning, icon: icon);

  static IconData _icon(QfSnackBarType type) => switch (type) {
    QfSnackBarType.success => LucideIcons.check,
    QfSnackBarType.error => LucideIcons.alertCircle,
    QfSnackBarType.warning => LucideIcons.alertTriangle,
    QfSnackBarType.info => LucideIcons.info,
  };
}
