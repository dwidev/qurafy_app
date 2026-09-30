/// Body `PATCH /api/v1/notifications/:id` (`docs/api-contract.md` §5.2).
class UpdateNotificationRequestModel {
  final bool isRead;

  const UpdateNotificationRequestModel({required this.isRead});

  Map<String, dynamic> toJson() => {'isRead': isRead};
}
