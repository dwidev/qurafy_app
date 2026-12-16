import 'package:injectable/injectable.dart';

import '../../../../core/localization/localized_copy.dart';
import '../../../../core/services/system_notification_presenter.dart';
import '../../../notification/domain/entities/notification_category.dart';

/// Notifikasi lokal versi haid, mengikuti pola notifikasi selesai jeda manual:
/// dikirim lewat [SystemNotificationPresenter] saat haid selesai lebih cepat
/// dari perkiraan H.
@lazySingleton
class HaidNotificationCenter {
  final SystemNotificationPresenter _presenter;

  HaidNotificationCenter(this._presenter);

  static const String _endedEarlyId = 'haid_period_ended_early';

  Future<void> endedEarly({required String language}) async {
    final l10n = await localizationsFor(language);
    return _presenter.show(
      title: l10n.haidNotifEndedEarlyTitle,
      body: l10n.haidNotifEndedEarlyBody,
      category: NotificationCategory.pencapaian,
      notificationId: _endedEarlyId,
    );
  }
}
