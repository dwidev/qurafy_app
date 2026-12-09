import 'entitlements_model.dart';

/// Response `POST /subscriptions/verify`: entitlement + lencana baru.
class VerifyPurchaseResponse {
  final EntitlementsModel entitlements;
  final List<String> newlyUnlocked;

  const VerifyPurchaseResponse({
    required this.entitlements,
    this.newlyUnlocked = const [],
  });

  factory VerifyPurchaseResponse.fromJson(Map<String, dynamic> json) {
    final rawCodes = json['newlyUnlocked'];
    return VerifyPurchaseResponse(
      entitlements: EntitlementsModel.fromJson(json),
      newlyUnlocked: rawCodes is List
          ? rawCodes.whereType<String>().toList(growable: false)
          : const [],
    );
  }
}
