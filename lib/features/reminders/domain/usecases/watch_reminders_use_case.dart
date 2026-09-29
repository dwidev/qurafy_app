import 'package:injectable/injectable.dart';

import '../entities/reminder_settings.dart';
import '../repositories/reminder_repository.dart';

/// Perubahan preferensi pengingat dari server. Berupa `Stream` mentah seperti
/// `WatchPlanUpdatedUseCase`, bukan `StreamUseCase`, karena kegagalannya sudah
/// ditangani di sisi baca.
@injectable
class WatchRemindersUseCase {
  final ReminderRepository _repository;

  const WatchRemindersUseCase(this._repository);

  Stream<ReminderSettings> call() => _repository.onRemindersUpdated;
}
