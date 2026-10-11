import '../../domain/entities/group_user.dart';

/// DTO pengguna untuk undang manual (`docs/api-contract.md` §3.20.13).
class GroupUserModel extends GroupUser {
  const GroupUserModel({
    required super.id,
    required super.name,
    super.image,
  });

  factory GroupUserModel.fromJson(Map<String, dynamic> json) {
    return GroupUserModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      // `null` sah: kandidat belum punya foto → avatar inisial (§3.20.13).
      image: json['image'] as String?,
    );
  }
}
