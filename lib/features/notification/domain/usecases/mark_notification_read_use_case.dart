import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/notification_category.dart';
import '../repositories/notification_repository.dart';

class MarkNotificationReadParams extends Equatable {
  final String id;
  final bool isRead;

  /// Kategori barisnya, dipakai untuk menyesuaikan lencana tanpa permintaan
  /// lanjutan. Boleh null bila pemanggil tidak tahu.
  final NotificationCategory? category;

  const MarkNotificationReadParams({
    required this.id,
    this.isRead = true,
    this.category,
  });

  @override
  List<Object?> get props => [id, isRead, category];
}

/// Server menjawab `204` tanpa syarat, termasuk untuk id yang tidak dikenal,
/// jadi tidak ada kegagalan "tidak ditemukan" yang perlu ditangani pemanggil.
@injectable
class MarkNotificationReadUseCase
    extends UseCase<void, MarkNotificationReadParams> {
  final NotificationRepository _repository;

  const MarkNotificationReadUseCase(this._repository);

  @override
  Future<void> processCall(MarkNotificationReadParams params) {
    return _repository.markRead(
      params.id,
      isRead: params.isRead,
      category: params.category,
    );
  }
}
