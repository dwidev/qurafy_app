import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:qurafy_app/features/subscription/domain/usecases/acknowledge_entitlement_trophies_use_case.dart';

class _MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  late _MockSubscriptionRepository repository;
  late AcknowledgeEntitlementTrophiesUseCase useCase;

  setUp(() {
    repository = _MockSubscriptionRepository();
    useCase = AcknowledgeEntitlementTrophiesUseCase(repository);
  });

  test('meneruskan semua kode ke repository', () async {
    when(() => repository.acknowledgeEntitlementTrophies(any()))
        .thenAnswer((_) async {});

    final result = await useCase(
      const AcknowledgeEntitlementTrophiesParams([
        'first_pro_member',
        'mystery_code',
      ]),
    );

    expect(result.isRight(), isTrue);
    verify(
      () => repository.acknowledgeEntitlementTrophies([
        'first_pro_member',
        'mystery_code',
      ]),
    ).called(1);
  });

  test('daftar kosong tidak memanggil server', () async {
    final result = await useCase(
      const AcknowledgeEntitlementTrophiesParams([]),
    );

    expect(result.isRight(), isTrue);
    verifyNever(() => repository.acknowledgeEntitlementTrophies(any()));
  });

  test('kegagalan server menjadi Left, bukan exception', () async {
    when(() => repository.acknowledgeEntitlementTrophies(any()))
        .thenThrow(const NetworkException(message: 'offline'));

    final result = await useCase(
      const AcknowledgeEntitlementTrophiesParams(['first_pro_member']),
    );

    expect(result.isLeft(), isTrue);
  });
}
