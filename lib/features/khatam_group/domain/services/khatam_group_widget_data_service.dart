import 'package:injectable/injectable.dart';

import '../../../../core/services/widget_data_service.dart';
import '../entities/khatam_group.dart';

/// Snapshot grup Khatam Bareng untuk widget: nama, progres kolektif, dan
/// inisial anggota sebagai bulatan avatar.
@lazySingleton
class KhatamGroupWidgetDataService extends WidgetDataService {
  /// `null` mengosongkan widget — pengguna tidak sedang ikut grup mana pun.
  Future<void> sync(KhatamGroup? group) async {
    if (group == null) {
      await clearSnapshot('clearKhatamGroup');
      return;
    }

    await writeSnapshot('updateKhatamGroup', {
      'name': group.name,
      'mode': group.mode.label,
      'memberCount': group.memberCount,
      'percent': group.collectiveProgressPercent,
      'daysRemaining': group.daysRemaining,
      'isStarted': group.isStarted,
      'isComplete': group.isComplete,
      'members': [for (final member in group.members.take(5)) member.initials],
    });
  }

  Future<void> clear() => clearSnapshot('clearKhatamGroup');
}
