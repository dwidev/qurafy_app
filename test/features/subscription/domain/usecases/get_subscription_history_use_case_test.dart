import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/get_subscription_history_use_case.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

SubscriptionHistoryEntry _entry(DateTime occurredAt) =>
    SubscriptionHistoryEntry(
      type: SubscriptionHistoryType.purchase,
      productId: 'qurafy_pro_monthly',
      occurredAt: occurredAt,
    );

void main() {
  late MockSubscriptionRepository repository;
  late GetSubscriptionHistoryUseCase useCase;

  setUp(() {
    repository = MockSubscriptionRepository();
    useCase = GetSubscriptionHistoryUseCase(repository);
  });

  test('returns entries newest first regardless of server order', () async {
    when(() => repository.getHistory(limit: any(named: 'limit'))).thenAnswer(
      (_) async => [
        _entry(DateTime.utc(2026, 10, 1)),
        _entry(DateTime.utc(2026, 12, 1)),
        _entry(DateTime.utc(2026, 11, 1)),
      ],
    );

    final result = await useCase(const GetSubscriptionHistoryParams());

    final entries = result.getOrElse((_) => throw StateError('gagal'));
    expect(entries.map((e) => e.occurredAt), [
      DateTime.utc(2026, 12, 1),
      DateTime.utc(2026, 11, 1),
      DateTime.utc(2026, 10, 1),
    ]);
  });

  test('passes the requested limit through', () async {
    when(() => repository.getHistory(limit: any(named: 'limit')))
        .thenAnswer((_) async => []);

    await useCase(const GetSubscriptionHistoryParams(limit: 5));

    verify(() => repository.getHistory(limit: 5)).called(1);
  });
}
