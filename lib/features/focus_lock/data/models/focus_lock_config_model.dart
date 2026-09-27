import '../../domain/entities/focus_lock_config.dart';

/// Representasi JSON dari [FocusLockConfig], persis seperti schema storage.
///
/// `selectionBlob` diperlakukan opaque: model ini menyimpannya apa adanya dan
/// tidak pernah membaca isinya.
class FocusLockConfigModel {
  final String? selectionBlob;
  final List<String> blockedPackages;
  final String authStatus;
  final int blockedCount;
  final int updatedAtMillis;

  const FocusLockConfigModel({
    this.selectionBlob,
    this.blockedPackages = const [],
    required this.authStatus,
    required this.blockedCount,
    required this.updatedAtMillis,
  });

  factory FocusLockConfigModel.fromJson(Map<String, dynamic> json) {
    return FocusLockConfigModel(
      selectionBlob: json['selectionBlob'] as String?,
      // Kunci ini tidak wajib: config yang ditulis sebelum Android ada hanya
      // punya `selectionBlob`. Kalau diwajibkan, `FocusLockLocalDataSource`
      // menganggap datanya rusak dan pilihan aplikasi user iOS yang sudah
      // tersimpan ikut terhapus.
      blockedPackages:
          (json['blockedPackages'] as List?)?.cast<String>() ?? const [],
      authStatus: json['authStatus'] as String,
      blockedCount: json['blockedCount'] as int,
      updatedAtMillis: json['updatedAtMillis'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'selectionBlob': selectionBlob,
      'blockedPackages': blockedPackages,
      'authStatus': authStatus,
      'blockedCount': blockedCount,
      'updatedAtMillis': updatedAtMillis,
    };
  }

  factory FocusLockConfigModel.fromDomain(FocusLockConfig config) {
    return FocusLockConfigModel(
      selectionBlob: config.selectionBlob,
      blockedPackages: config.blockedPackages,
      authStatus: config.authStatus,
      blockedCount: config.blockedCount,
      updatedAtMillis: config.updatedAtMillis,
    );
  }

  FocusLockConfig toDomain() {
    return FocusLockConfig(
      selectionBlob: selectionBlob,
      blockedPackages: blockedPackages,
      authStatus: authStatus,
      blockedCount: blockedCount,
      updatedAtMillis: updatedAtMillis,
    );
  }
}
