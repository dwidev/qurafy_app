/// Body `DELETE /api/v1/reminders/devices` (`docs/api-contract.md` §4.5).
///
/// Token dikirim pada body, bukan query string, supaya ia tidak ikut tercatat
/// di log akses server.
class UnregisterDeviceRequestModel {
  final String token;

  const UnregisterDeviceRequestModel({required this.token});

  Map<String, dynamic> toJson() {
    return {'token': token};
  }
}
