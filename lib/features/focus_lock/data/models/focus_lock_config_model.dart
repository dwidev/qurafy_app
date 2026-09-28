import '../../domain/entities/focus_lock_config.dart';

/// Representasi JSON dari [FocusLockConfig], persis seperti schema storage.
///
/// `selectionBlob` diperlakukan opaque: model ini menyimpannya apa adanya dan
/// tidak pernah membaca isinya.
///
/// Config lama yang masih membawa `blockedPackages` tetap bisa dibaca: parser
/// di sini ditulis tangan dan mengabaikan kunci yang tidak dikenal.
class FocusLockConfigModel {
  final String? selectionBlob;
  final String authStatus;
  final int blockedCount;
  final int updatedAtMillis;

  const FocusLockConfigModel({
    this.selectionBlob,
    required this.authStatus,
    required this.blockedCount,
    required this.updatedAtMillis,
  });

  factory FocusLockConfigModel.fromJson(Map<String, dynamic> json) {
    return FocusLockConfigModel(
      selectionBlob: json['selectionBlob'] as String?,
      authStatus: json['authStatus'] as String,
      blockedCount: json['blockedCount'] as int,
      updatedAtMillis: json['updatedAtMillis'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'selectionBlob': selectionBlob,
      'authStatus': authStatus,
      'blockedCount': blockedCount,
      'updatedAtMillis': updatedAtMillis,
    };
  }

  factory FocusLockConfigModel.fromDomain(FocusLockConfig config) {
    return FocusLockConfigModel(
      selectionBlob: config.selectionBlob,
      authStatus: config.authStatus,
      blockedCount: config.blockedCount,
      updatedAtMillis: config.updatedAtMillis,
    );
  }

  FocusLockConfig toDomain() {
    return FocusLockConfig(
      selectionBlob: selectionBlob,
      authStatus: authStatus,
      blockedCount: blockedCount,
      updatedAtMillis: updatedAtMillis,
    );
  }
}
