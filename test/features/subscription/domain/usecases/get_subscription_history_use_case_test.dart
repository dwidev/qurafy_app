import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/subscription/domain/entities/subscription_history_entry.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/get_subscription_history_use_case.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

SubscriptionHistoryEntry _entry(
  DateTime occurredAt, {
  SubscriptionHistoryType type = SubscriptionHistoryType.purchase,
}) => SubscriptionHistoryEntry(
  type: type,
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

  test('current stays first even with the oldest date', () async {
    when(() => repository.getHistory(limit: any(named: 'limit'))).thenAnswer(
      (_) async => [
        _entry(DateTime.utc(2025, 1, 1), type: SubscriptionHistoryType.current),
        _entry(
          DateTime.utc(2026, 12, 1),
          type: SubscriptionHistoryType.renewal,
        ),
        _entry(DateTime.utc(2026, 11, 1)),
      ],
    );

    final result = await useCase(const GetSubscriptionHistoryParams());

    final entries = result.getOrElse((_) => throw StateError('gagal'));
    expect(entries.map((e) => e.type), [
      SubscriptionHistoryType.current,
      SubscriptionHistoryType.renewal,
      SubscriptionHistoryType.purchase,
    ]);
  });

  test('keeps the server order of the remaining events', () async {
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
      DateTime.utc(2026, 10, 1),
      DateTime.utc(2026, 12, 1),
      DateTime.utc(2026, 11, 1),
    ]);
  });

  test('an empty history stays empty', () async {
    when(() => repository.getHistory(limit: any(named: 'limit')))
        .thenAnswer((_) async => []);

    final result = await useCase(const GetSubscriptionHistoryParams());

    expect(result.getOrElse((_) => throw StateError('gagal')), isEmpty);
  });

  test('passes the requested limit through', () async {
    when(() => repository.getHistory(limit: any(named: 'limit')))
        .thenAnswer((_) async => []);

    await useCase(const GetSubscriptionHistoryParams(limit: 5));

    verify(() => repository.getHistory(limit: 5)).called(1);
  });
}
