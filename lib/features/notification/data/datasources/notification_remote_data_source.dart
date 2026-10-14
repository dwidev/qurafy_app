import 'package:injectable/injectable.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_update.dart';
import '../models/notification_page_result_model.dart';
import '../models/notification_preferences_model.dart';
import '../models/notification_unread_count_model.dart';
import '../models/requests/mark_all_read_request_model.dart';
import '../models/requests/update_notification_preferences_request_model.dart';
import '../models/requests/update_notification_request_model.dart';

abstract class NotificationRemoteDataSource {
  Future<NotificationPageResultModel> getNotifications({
    NotificationCategory? category,
    int page = 1,
    int limit = 10,
    bool unreadOnly = false,
  });

  Future<void> markRead(String id, {bool isRead = true});

  Future<NotificationUnreadCountModel> markAllRead({
    NotificationCategory? category,
  });

  Future<NotificationUnreadCountModel> getUnreadCount();

  Future<NotificationPreferencesModel> getPreferences();

  Future<NotificationPreferencesModel> updatePreferences(
    NotificationUpdate update,
  );
}

@LazySingleton(as: NotificationRemoteDataSource)
class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final DioClient _client;

  const NotificationRemoteDataSourceImpl(this._client);

  @override
  Future<NotificationPageResultModel> getNotifications({
    NotificationCategory? category,
    int page = 1,
    int limit = 10,
    bool unreadOnly = false,
  }) async {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};
    if (category != null) queryParams['category'] = category.wireValue;
    if (unreadOnly) queryParams['unreadOnly'] = true;

    final response = await _client.get(
      ApiEndpoints.notifications,
      queryParameters: queryParams,
    );

    return NotificationPageResultModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<void> markRead(String id, {bool isRead = true}) async {
    final request = UpdateNotificationRequestModel(isRead: isRead);

    // Server menjawab `204` tanpa syarat, termasuk untuk id yang tidak dikenal
    // maupun id milik pengguna lain — ketiadaannya disengaja, jadi tidak ada
    // penanganan "tidak ditemukan" di sisi ini.
    await _client.patch(ApiEndpoints.notification(id), data: request.toJson());
  }

  @override
  Future<NotificationUnreadCountModel> markAllRead({
    NotificationCategory? category,
  }) async {
    final request = MarkAllReadRequestModel(category: category);

    final response = await _client.post(
      ApiEndpoints.notificationsReadAll,
      data: request.toJson(),
    );

    // §5.3 mengembalikan `unreadCount`, bukan `total`/`byCategory` seperti §5.4.
    // Memakai `fromJson` di sini akan menghasilkan 0 pada setiap penandaan
    // semua — lencana langsung kosong padahal masih ada sisa.
    return NotificationUnreadCountModel.fromMarkAllReadJson(
      _data(response.data as Map<String, dynamic>),
    );
  }

  @override
  Future<NotificationUnreadCountModel> getUnreadCount() async {
    final response = await _client.get(ApiEndpoints.notificationsUnreadCount);
    return NotificationUnreadCountModel.fromJson(
      _data(response.data as Map<String, dynamic>),
    );
  }

  @override
  Future<NotificationPreferencesModel> getPreferences() async {
    final response = await _client.get(ApiEndpoints.notificationPreferences);
    return NotificationPreferencesModel.fromJson(
      _data(response.data as Map<String, dynamic>),
    );
  }

  @override
  Future<NotificationPreferencesModel> updatePreferences(
    NotificationUpdate update,
  ) async {
    final request = UpdateNotificationPreferencesRequestModel.fromDomain(
      update,
    );

    final response = await _client.patch(
      ApiEndpoints.notificationPreferences,
      data: request.toJson(),
    );

    return NotificationPreferencesModel.fromJson(
      _data(response.data as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> _data(Map<String, dynamic> body) =>
      body['data'] as Map<String, dynamic>;
}
