import 'package:injectable/injectable.dart';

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
  Future<void> planPaused({required DateTime projectedTargetDate}) {
    return _presenter.show(
      title: 'Istirahat sejenak, bukan berhenti',
      body:
          'Jeda bacaanmu tercatat. Target khatam menanti di '
          '${fmt.formatShortDate(projectedTargetDate.toLocal())} — ketika '
          'kamu kembali, kami siap menemanimu lagi.',
      category: NotificationCategory.pencapaian,
      notificationId: _pausedId,
    );
  }

  /// Jeda berakhir dan rencana lanjut. Menyambut, bukan sekadar melaporkan.
  Future<void> planResumed({
    required DateTime newTargetDate,
    required int shiftDays,
  }) {
    final shiftLabel = shiftDays == 1
        ? '1 hari lebih panjang'
        : '$shiftDays hari lebih panjang';
    return _presenter.show(
      title: 'Alhamdulillah, kamu kembali',
      body:
          'Rencana lanjut dengan target baru di '
          '${fmt.formatShortDate(newTargetDate.toLocal())} ($shiftLabel). '
          'Satu halaman hari ini sudah jadi langkah yang berarti — ayo '
          'teruskan!',
      category: NotificationCategory.pencapaian,
      notificationId: _resumedId,
    );
  }

  /// Jadwal disesuaikan lewat Smart Recovery. Merayakan keputusan menata ulang
  /// alih-alih menyalahkan hari yang terlewat.
  Future<void> smartRecoveryApplied({required DateTime newTargetDate}) {
    return _presenter.show(
      title: 'Langkah baru, tetap bersama Al-Qur\'an',
      body:
          'Jadwalmu sudah dirapikan dengan lembut. Target khatam kini menanti '
          'di ${fmt.formatShortDate(newTargetDate.toLocal())} — setiap '
          'halaman hari ini tetap berarti. Ayo lanjutkan!',
      category: NotificationCategory.pencapaian,
      notificationId: _smartRecoveryId,
    );
  }
}
