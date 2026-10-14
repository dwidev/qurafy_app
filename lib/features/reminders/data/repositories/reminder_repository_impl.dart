import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_settings.dart';
import '../../domain/entities/reminder_update.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/reminder_remote_data_source.dart';

@LazySingleton(as: ReminderRepository)
class ReminderRepositoryImpl implements ReminderRepository {
  final ReminderRemoteDataSource _remoteDataSource;

  final _updatedController = StreamController<ReminderSettings>.broadcast();

  /// Salinan terakhir read model dari server. Dipakai agar layar yang dibuka
  /// ulang bisa tampil segera, dan dibuang saat pengguna keluar dari akun.
  ReminderSettings? _cached;

  ReminderRepositoryImpl(this._remoteDataSource);

  @override
  Stream<ReminderSettings> get onRemindersUpdated => _updatedController.stream;

  @override
  ReminderSettings? get cachedReminders => _cached;

  @override
  Future<ReminderSettings> getReminders() async {
    final settings = await _remoteDataSource.getReminders();
    _cached = settings;
    return settings;
  }

  @override
  Future<ReminderSettings> updateReminders(ReminderUpdate update) async {
    final settings = await _remoteDataSource.updateReminders(update);

    // Response `PATCH` sudah memuat read model penuh, jadi salinan di memori
    // disegarkan di sini: `effectiveSendTime` hasil pergeseran jam tenang
    // langsung terlihat tanpa permintaan ulang.
    _cached = settings;
    _updatedController.add(settings);
    return settings;
  }

  @override
  Future<void> disableReminders({ReminderKind? kind}) {
    return _remoteDataSource.disableReminders(kind: kind);
  }

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    String? deviceId,
  }) {
    return _remoteDataSource.registerDevice(
      token: token,
      platform: platform,
      deviceId: deviceId,
    );
  }

  @override
  Future<void> unregisterDevice({required String token}) {
    return _remoteDataSource.unregisterDevice(token: token);
  }

  @override
  Future<void> recordOpened(String reminderLogId, {String? source}) {
    return _remoteDataSource.recordOpened(reminderLogId, source: source);
  }

  @override
  void clearCache() {
    _cached = null;
  }
}
