import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/habit.dart';
import '../models/habit_model.dart';
import '../models/habit_entry_result_model.dart';
import '../models/prayer_checklist_model.dart';
import '../models/prayer_entry_result_model.dart';
import '../models/requests/create_habit_request_model.dart';
import '../models/requests/set_habit_entry_request_model.dart';
import '../models/requests/set_prayer_done_request_model.dart';
import '../models/requests/update_habit_request_model.dart';

abstract class HabitRemoteDataSource {
  Future<HabitDayModel> getHabits({
    HabitStatus status = HabitStatus.active,
    DateTime? from,
    DateTime? to,
  });

  Future<PrayerEntryResultModel> setPrayerDone({
    required String prayerKey,
    required DateTime date,
    required bool done,
  });

  Future<HabitModel> createHabit(Habit draft);

  Future<HabitModel> updateHabit(Habit habit);

  Future<HabitEntryResultModel> setHabitEntry({
    required String habitId,
    required DateTime date,
    required int value,
  });

  Future<HabitModel> setHabitPinned(String habitId, bool isPinned);

  Future<void> deleteHabit(String habitId);
}

@LazySingleton(as: HabitRemoteDataSource)
class HabitRemoteDataSourceImpl implements HabitRemoteDataSource {
  final DioClient _client;

  const HabitRemoteDataSourceImpl(this._client);

  @override
  Future<HabitDayModel> getHabits({
    HabitStatus status = HabitStatus.active,
    DateTime? from,
    DateTime? to,
  }) async {
    final response = await _client.get(
      ApiEndpoints.habits,
      queryParameters: {
        'status': status.wireValue,
        if (from != null) 'from': _dateKey(from),
        if (to != null) 'to': _dateKey(to),
      },
    );

    final body = response.data as Map<String, dynamic>;
    return HabitDayModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  @override
  Future<PrayerEntryResultModel> setPrayerDone({
    required String prayerKey,
    required DateTime date,
    required bool done,
  }) async {
    final request = SetPrayerDoneRequestModel(done: done);
    final response = await _client.put(
      ApiEndpoints.habitPrayerEntry(prayerKey, _dateKey(date)),
      data: request.toJson(),
    );

    final body = response.data as Map<String, dynamic>;
    return PrayerEntryResultModel.fromJson(
      body['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<HabitModel> createHabit(Habit draft) async {
    final request = CreateHabitRequestModel.fromDomain(draft);
    final response = await _client.post(
      ApiEndpoints.habits,
      data: request.toJson(),
    );

    final body = response.data as Map<String, dynamic>;
    return HabitModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  @override
  Future<HabitModel> updateHabit(Habit habit) async {
    final request = UpdateHabitRequestModel.fromDomain(habit);
    final response = await _client.patch(
      ApiEndpoints.habitDetail(habit.id),
      data: request.toJson(),
    );

    final body = response.data as Map<String, dynamic>;
    return HabitModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  @override
  Future<HabitEntryResultModel> setHabitEntry({
    required String habitId,
    required DateTime date,
    required int value,
  }) async {
    final request = SetHabitEntryRequestModel(value: value);
    final response = await _client.put(
      ApiEndpoints.habitEntry(habitId, _dateKey(date)),
      data: request.toJson(),
    );

    final body = response.data as Map<String, dynamic>;
    return HabitEntryResultModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  @override
  Future<HabitModel> setHabitPinned(String habitId, bool isPinned) async {
    final request = UpdateHabitRequestModel(isPinned: isPinned);
    final response = await _client.patch(
      ApiEndpoints.habitDetail(habitId),
      data: request.toJson(),
    );

    final body = response.data as Map<String, dynamic>;
    return HabitModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    await _client.delete(ApiEndpoints.habitDetail(habitId));
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
