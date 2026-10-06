import '../../../domain/repositories/khatam_group_repository.dart';

/// DTO request pembaruan grup (`docs/api-contract.md` §3.20.9).
///
/// Kirim hanya field yang berubah; `mode` tidak boleh ada di sini (terkunci).
class UpdateGroupRequestModel {
  final String? name;
  final String? targetDate;

  const UpdateGroupRequestModel({this.name, this.targetDate});

  factory UpdateGroupRequestModel.fromDomain(UpdateGroupParams params) {
    return UpdateGroupRequestModel(
      name: params.name,
      targetDate: params.targetDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (name != null) 'name': name,
      if (targetDate != null) 'targetDate': targetDate,
    };
  }
}
