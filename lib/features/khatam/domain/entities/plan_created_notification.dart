import 'package:equatable/equatable.dart';

import '../../../notification/domain/entities/notification_category.dart';

/// Notifikasi lokal yang menyertai pembuatan plan khatam pertama, dikirim
/// server pada `data.notification` respons create plan
/// (`docs/api-contract.md` §3.2).
///
/// Teks [title] dan [body] disusun server dan dipakai apa adanya — aplikasi
/// tidak menyusun ulang kalimatnya (`BR-NOTIF-3`). [notificationId] menautkan
/// momen ini ke baris yang sama di pusat pemberitahuan, sehingga ketukan
/// notifikasi dapat menandainya terbaca.
class PlanCreatedNotification extends Equatable {
  final String notificationId;
  final NotificationCategory category;
  final String kind;
  final String title;
  final String body;

  const PlanCreatedNotification({
    required this.notificationId,
    required this.category,
    required this.kind,
    required this.title,
    required this.body,
  });

  @override
  List<Object?> get props => [notificationId, category, kind, title, body];
}
