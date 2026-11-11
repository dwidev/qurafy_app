import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/zakat/domain/repositories/gold_price_repository.dart';
import 'package:qurafy_app/features/zakat/domain/usecases/get_gold_price_per_gram_use_case.dart';

class _FakeGoldPriceRepository implements GoldPriceRepository {
  final double idrPerOunce;
  bool? lastForceRefresh;

  _FakeGoldPriceRepository({required this.idrPerOunce});

  @override
  Future<double> getIdrPerOunce({bool forceRefresh = false}) async {
    lastForceRefresh = forceRefresh;
    return idrPerOunce;
  }
}

void main() {
  test('konversi rupiah per troy ounce ke rupiah per gram', () async {
    final repository = _FakeGoldPriceRepository(idrPerOunce: 73631827.5);
    final useCase = GetGoldPricePerGramUseCase(repository);

    final result = await useCase(const GetGoldPriceParams());

    final goldPrice = result.getOrElse((_) => throw StateError('gagal'));
    expect(goldPrice.pricePerGram, 2367318);
    expect(repository.lastForceRefresh, isFalse);
  });

  test('forceRefresh diteruskan ke repository', () async {
    final repository = _FakeGoldPriceRepository(idrPerOunce: 73631827.5);
    final useCase = GetGoldPricePerGramUseCase(repository);

    await useCase(const GetGoldPriceParams(forceRefresh: true));

    expect(repository.lastForceRefresh, isTrue);
  });
}
