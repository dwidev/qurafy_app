import '../../../domain/entities/notification_category.dart';

/// Body `POST /api/v1/notifications/read-all` (`docs/api-contract.md` §5.3).
///
/// Body boleh kosong: tanpa [category], seluruh kategori ditandai. Karena itu
/// `toJson` mengembalikan peta kosong, bukan peta berisi null.
class MarkAllReadRequestModel {
  final NotificationCategory? category;

  const MarkAllReadRequestModel({this.category});

  Map<String, dynamic> toJson() => {'category': ?category?.wireValue};
}
