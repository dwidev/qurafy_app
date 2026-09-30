import '../../../domain/entities/notification_update.dart';

/// Body `PATCH /api/v1/notifications/preferences` (`docs/api-contract.md` §5.6).
///
/// Field yang tidak berubah tidak dikirim sama sekali: `null` berarti "jangan
/// diubah", jadi elemen null-aware di [toJson] bukan kerapian, melainkan
/// bagian dari arti request.
class UpdateNotificationPreferencesRequestModel {
  final NotificationUpdate update;

  const UpdateNotificationPreferencesRequestModel(this.update);

  factory UpdateNotificationPreferencesRequestModel.fromDomain(
    NotificationUpdate update,
  ) {
    return UpdateNotificationPreferencesRequestModel(update);
  }

  Map<String, dynamic> toJson() => {
    'hikmahEnabled': ?update.hikmahEnabled,
    'hikmahSendHour': ?update.hikmahSendHour,
    'pencapaianEnabled': ?update.pencapaianEnabled,
  };
}
