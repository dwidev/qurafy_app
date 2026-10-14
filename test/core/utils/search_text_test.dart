import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/utils/search_text.dart';

void main() {
  group('normalizeForSearch', () {
    test('huruf kecil semua & buang non-alfanumerik', () {
      expect(normalizeForSearch('Al-Fatihah'), 'alfatihah');
      expect(normalizeForSearch("Ali 'Imran"), 'aliimran');
      expect(normalizeForSearch('An-Naba 78'), 'annaba78');
      expect(normalizeForSearch('  At-Taubah  '), 'attaubah');
    });

    test('teks kosong tetap kosong', () {
      expect(normalizeForSearch(''), '');
      expect(normalizeForSearch('   ---  '), '');
    });
  });

  group('matchesQuery', () {
    test('abaikan tanda hubung & spasi', () {
      expect(matchesQuery('Al-Fatihah', 'al fatiha'), isTrue);
      expect(matchesQuery('Al-Fatihah', 'alfatiha'), isTrue);
      expect(matchesQuery('Al-Fatihah', 'AL-FATIHAH'), isTrue);
    });

    test('cocok sebagian kata (contains)', () {
      expect(matchesQuery('Al-Baqarah', 'baqar'), isTrue);
      expect(matchesQuery('Al-Baqarah', 'fatihah'), isFalse);
    });

    test('query kosong selalu cocok', () {
      expect(matchesQuery('Al-Fatihah', ''), isTrue);
      expect(matchesQuery('Al-Fatihah', '   '), isTrue);
    });

    test('abaikan apostrof pada nama berspasi', () {
      expect(matchesQuery("Ali 'Imran", 'ali imran'), isTrue);
      expect(matchesQuery("Ali 'Imran", 'imran'), isTrue);
    });
  });
}
