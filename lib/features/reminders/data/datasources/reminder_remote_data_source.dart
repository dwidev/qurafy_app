import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/reminder_kind.dart';
import '../../domain/entities/reminder_update.dart';
import '../models/reminder_settings_model.dart';
import '../models/requests/record_opened_request_model.dart';
import '../models/requests/register_device_request_model.dart';
import '../models/requests/unregister_device_request_model.dart';
import '../models/requests/update_reminders_request_model.dart';

abstract class ReminderRemoteDataSource {
  Future<ReminderSettingsModel> getReminders();
  Future<ReminderSettingsModel> updateReminders(ReminderUpdate update);
  Future<void> disableReminders({ReminderKind? kind});
  Future<void> registerDevice({
    required String token,
    required String platform,
    String? deviceId,
  });
  Future<void> unregisterDevice({required String token});
  Future<void> recordOpened(String reminderLogId, {String? source});
}

@LazySingleton(as: ReminderRemoteDataSource)
class ReminderRemoteDataSourceImpl implements ReminderRemoteDataSource {
  final DioClient _client;

  const ReminderRemoteDataSourceImpl(this._client);

  @override
  Future<ReminderSettingsModel> getReminders() async {
    final response = await _client.get(ApiEndpoints.reminders);
    return _parseSettings(response.data);
  }

  @override
  Future<ReminderSettingsModel> updateReminders(ReminderUpdate update) async {
    final request = UpdateRemindersRequestModel.fromDomain(update);
    final response = await _client.patch(
      ApiEndpoints.reminders,
      data: request.toJson(),
    );
    return _parseSettings(response.data);
  }

  @override
  Future<void> disableReminders({ReminderKind? kind}) async {
    await _client.post(
      ApiEndpoints.remindersDisable,
      data: kind == null ? null : {'kind': kind.wireValue},
    );
  }

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    String? deviceId,
  }) async {
    final request = RegisterDeviceRequestModel(
      token: token,
      platform: platform,
      deviceId: deviceId,
    );
    await _client.post(ApiEndpoints.remindersDevices, data: request.toJson());
  }

  @override
  Future<void> unregisterDevice({required String token}) async {
    final request = UnregisterDeviceRequestModel(token: token);

    // Token wajib lewat body, bukan query string, supaya ia tidak ikut
    // tercatat di log akses server. Dio membuang body pada DELETE kecuali
    // dinyatakan lewat `Options`, jadi opsi ini bukan pilihan gaya.
    await _client.delete(
      ApiEndpoints.remindersDevices,
      data: request.toJson(),
      options: Options(contentType: Headers.jsonContentType),
    );
  }

  @override
  Future<void> recordOpened(String reminderLogId, {String? source}) async {
    final request = RecordOpenedRequestModel(source: source ?? 'push_tap');
    await _client.post(
      ApiEndpoints.reminderOpened(reminderLogId),
      data: request.toJson(),
    );
  }

  ReminderSettingsModel _parseSettings(Object? body) {
    final raw = body as Map<String, dynamic>;
    return ReminderSettingsModel.fromJson(raw['data'] as Map<String, dynamic>);
  }
}
