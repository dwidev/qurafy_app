import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/share_card/domain/utils/share_card_arabic_number.dart';

void main() {
  test('digit Latin diganti angka Arab-Indic, pemisah tetap', () {
    expect(shareCardArabicNumberLabel('2:255'), '٢:٢٥٥');
    expect(shareCardArabicNumberLabel('70–72'), '٧٠–٧٢');
  });
}
