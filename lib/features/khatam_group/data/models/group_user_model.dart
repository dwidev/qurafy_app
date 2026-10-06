import '../../domain/entities/group_user.dart';

/// DTO pengguna untuk undang manual (`docs/api-contract.md` §3.20.13).
class GroupUserModel extends GroupUser {
  const GroupUserModel({required super.id, required super.name});

  factory GroupUserModel.fromJson(Map<String, dynamic> json) {
    return GroupUserModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}
