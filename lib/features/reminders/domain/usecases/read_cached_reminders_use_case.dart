import 'package:injectable/injectable.dart';

import '../entities/reminder_settings.dart';
import '../repositories/reminder_repository.dart';

/// Read model terakhir dari server, bila sudah pernah dibaca pada sesi ini.
///
/// Dipakai layar pengaturan untuk tampil segera dengan nilai terakhir, lalu
/// menyegarkannya — nilai ini selalu dari server, tidak pernah dirakit di
/// aplikasi.
@injectable
class ReadCachedRemindersUseCase {
  final ReminderRepository _repository;

  const ReadCachedRemindersUseCase(this._repository);

  ReminderSettings? call() => _repository.cachedReminders;
}
