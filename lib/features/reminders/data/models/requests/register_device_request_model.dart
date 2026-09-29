/// Body `POST /api/v1/reminders/devices` (`docs/api-contract.md` §4.4).
class RegisterDeviceRequestModel {
  final String token;
  final String platform;
  final String? deviceId;

  const RegisterDeviceRequestModel({
    required this.token,
    required this.platform,
    this.deviceId,
  });

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'platform': platform,
      if (deviceId != null && deviceId!.isNotEmpty) 'deviceId': deviceId,
    };
  }
}
