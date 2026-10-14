/// DTO request consent (`docs/api-contract.md` §3.20.10).
class GroupConsentRequestModel {
  final bool visibilityOn;

  const GroupConsentRequestModel({required this.visibilityOn});

  Map<String, dynamic> toJson() => {'visibilityOn': visibilityOn};
}
