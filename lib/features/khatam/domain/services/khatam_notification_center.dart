import 'package:injectable/injectable.dart';

import '../../../../core/localization/localized_copy.dart';
import '../../../../core/services/system_notification_presenter.dart';
import '../../../notification/domain/entities/notification_category.dart';
import '../../presentation/utils/plan_formatters.dart' as fmt;

@lazySingleton
class KhatamNotificationCenter {
  final SystemNotificationPresenter _presenter;

  KhatamNotificationCenter(this._presenter);

  static const String _pausedId = 'khatam_plan_paused';
  static const String _resumedId = 'khatam_plan_resumed';
  static const String _smartRecoveryId = 'khatam_smart_recovery';

  /// Jeda rencana dimulai. Menekankan bahwa berhenti sejenak bukan kegagalan,
  /// dan bacaan yang sudah selesai tetap aman.
  Future<void> planPaused({
    required DateTime projectedTargetDate,
    required String language,
  }) async {
    final l10n = await localizationsFor(language);
    return _presenter.show(
      title: l10n.khatamNotifPausedTitle,
      body: l10n.khatamNotifPausedBody(
        fmt.formatShortDate(projectedTargetDate.toLocal()),
      ),
      category: NotificationCategory.pencapaian,
      notificationId: _pausedId,
    );
  }

  /// Jeda berakhir dan rencana lanjut. Menyambut, bukan sekadar melaporkan.
  Future<void> planResumed({
    required DateTime newTargetDate,
    required int shiftDays,
    required String language,
  }) async {
    final l10n = await localizationsFor(language);
    return _presenter.show(
      title: l10n.khatamNotifResumedTitle,
      body: l10n.khatamNotifResumedBody(
        fmt.formatShortDate(newTargetDate.toLocal()),
        l10n.khatamNotifResumedShift(shiftDays),
      ),
      category: NotificationCategory.pencapaian,
      notificationId: _resumedId,
    );
  }

  /// Jadwal disesuaikan lewat Smart Recovery. Merayakan keputusan menata ulang
  /// alih-alih menyalahkan hari yang terlewat.
  Future<void> smartRecoveryApplied({
    required DateTime newTargetDate,
    required String language,
  }) async {
    final l10n = await localizationsFor(language);
    return _presenter.show(
      title: l10n.khatamNotifRecoveryTitle,
      body: l10n.khatamNotifRecoveryBody(
        fmt.formatShortDate(newTargetDate.toLocal()),
      ),
      category: NotificationCategory.pencapaian,
      notificationId: _smartRecoveryId,
    );
  }
}
