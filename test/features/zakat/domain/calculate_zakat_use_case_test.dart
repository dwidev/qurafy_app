import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/zakat/domain/usecases/calculate_zakat_use_case.dart';

void main() {
  const useCase = CalculateZakatUseCase();

  CalculateZakatParams params({required int amount, required int goldPrice}) {
    return CalculateZakatParams(amount: amount, goldPricePerGram: goldPrice);
  }

  group('CalculateZakatUseCase', () {
    test('harta di bawah nisab tidak dizakati', () {
      final result = useCase(params(amount: 5_000_000, goldPrice: 1_000_000));

      final calculation = result.getOrElse((_) => throw StateError('gagal'));
      expect(calculation.nisab, 85_000_000);
      expect(calculation.isDue, isFalse);
      expect(calculation.zakatAmount, 0);
    });

    test('harta tepat nisab dizakati 2,5%', () {
      final result = useCase(params(amount: 85_000_000, goldPrice: 1_000_000));

      final calculation = result.getOrElse((_) => throw StateError('gagal'));
      expect(calculation.isDue, isTrue);
      expect(calculation.zakatAmount, 2_125_000);
    });

    test('harta di atas nisab dizakati 2,5%', () {
      final result = useCase(params(amount: 100_000_000, goldPrice: 1_000_000));

      final calculation = result.getOrElse((_) => throw StateError('gagal'));
      expect(calculation.zakatAmount, 2_500_000);
    });

    test('nilai harta nol ditolak', () {
      final result = useCase(params(amount: 0, goldPrice: 1_000_000));

      expect(result.isLeft(), isTrue);
    });

    test('harga emas nol ditolak', () {
      final result = useCase(params(amount: 100_000_000, goldPrice: 0));

      expect(result.isLeft(), isTrue);
    });
  });
}
