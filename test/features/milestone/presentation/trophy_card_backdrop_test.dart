import 'package:flutter_test/flutter_test.dart';

import 'package:qurafy_app/features/milestone/presentation/widgets/trophy_card_backdrop.dart';
import 'package:qurafy_app/features/share_card/presentation/share_card_data.dart';

void main() {
  test('foto tampil lebih dulu, gradasi menyusul', () {
    final photos = trophyCardBackdrops.where((b) => b.isPhoto).toList();
    final gradients = trophyCardBackdrops.where((b) => !b.isPhoto).toList();

    expect(photos, isNotEmpty);
    expect(gradients, isNotEmpty);
    expect(
      trophyCardBackdrops.take(photos.length).every((b) => b.isPhoto),
      isTrue,
    );
    expect(
      gradients.map((b) => b.gradient).toSet(),
      ShareCardGradient.values.toSet(),
    );
  });

  test('gradasi terang memakai tinta gelap', () {
    final kapas = trophyCardBackdrops.firstWhere(
      (b) => b.gradient == ShareCardGradient.kapas,
    );
    final malam = trophyCardBackdrops.firstWhere(
      (b) => b.gradient == ShareCardGradient.malam,
    );

    expect(kapas.usesDarkInk, isTrue);
    expect(malam.usesDarkInk, isFalse);
    expect(trophyCardBackdrops.first.usesDarkInk, isFalse);
  });
}
